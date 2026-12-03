# 01_acs.R
# Household broadband SUBSCRIPTION (adoption) from ACS table B28002, NY counties.
#
# Measure used: households with "Broadband such as cable, fiber optic or DSL"
# (B28002_007) / total households (B28002_001).
# We deliberately do NOT use B28002_004 ("broadband of any type"), because it
# counts households whose only connection is a cellular data plan, which
# inflates adoption exactly where wired service is weakest.

library(tidycensus)
library(tidyverse)
library(sf)

for (d in "data/processed") dir.create(d, showWarnings = FALSE, recursive = TRUE)

ACS_YEAR <- 2024   # 2020-2024 5-year estimates (released Jan 29, 2026).
                   # Bump to 2025 once the 2021-2025 5-year release is out.

# --- Sanity-check variable labels before trusting the codes --------------------
vars <- load_variables(ACS_YEAR, "acs5", cache = TRUE) |>
  filter(str_starts(name, "B28002_"))
lab_007 <- vars$label[vars$name == "B28002_007"]
stopifnot(
  "B28002_007 label changed - check codes" =
    str_detect(lab_007, regex("cable, fiber optic or DSL", ignore_case = TRUE)) &&
    !str_detect(lab_007, "no other type")
)

acs_raw <- get_acs(
  geography = "county",
  state     = "NY",
  variables = c(
    hh_total     = "B28002_001",
    hh_wired_bb  = "B28002_007",  # cable/fiber/DSL (may also have other types)
    hh_any_bb    = "B28002_004",  # kept for comparison only
    hh_cell_only = "B28002_006",  # cellular data plan with no other type
    hh_no_access = "B28002_013"   # no internet access
  ),
  year     = ACS_YEAR,
  survey   = "acs5",
  geometry = TRUE,
  output   = "wide"
)

acs <- acs_raw |>
  mutate(
    county = str_remove(NAME, " County, New York"),
    wired_adopt     = hh_wired_bbE / hh_totalE,
    wired_adopt_moe = moe_prop(hh_wired_bbE, hh_totalE, hh_wired_bbM, hh_totalM),
    any_adopt       = hh_any_bbE / hh_totalE,
    cell_only_share = hh_cell_onlyE / hh_totalE,
    no_access_share = hh_no_accessE / hh_totalE,
    wired_adopt_cv  = (wired_adopt_moe / 1.645) / wired_adopt,
    # For a rate near 75%, CV is always tiny, so flag on the margin of error
    # in percentage points instead: how far could the true rate plausibly be?
    reliability     = case_when(
      wired_adopt_moe <= 0.015 ~ "high",
      wired_adopt_moe <= 0.025 ~ "medium",
      TRUE                     ~ "low"
    )
  ) |>
  select(GEOID, county, hh_total = hh_totalE, wired_adopt, wired_adopt_moe,
         wired_adopt_cv, reliability, any_adopt, cell_only_share,
         no_access_share, geometry)

stopifnot(nrow(acs) == 62)

st_write(acs, "data/processed/acs_ny_counties.geojson", delete_dsn = TRUE, quiet = TRUE)
message("ACS done: ", nrow(acs), " counties. Low-reliability counties: ",
        paste(acs$county[acs$reliability == "low"], collapse = ", "))
