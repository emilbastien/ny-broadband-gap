# 02_fcc.R
# Fixed broadband AVAILABILITY from the FCC National Broadband Map (BDC).
#
# MANUAL DOWNLOAD (the FCC site has no simple API for this file):
#   1. Go to https://broadbandmap.fcc.gov/data-download/nationwide-data
#   2. Pick the most recent "As of" date (write it in FCC_VINTAGE below).
#   3. Under Summary Data, download "Fixed Broadband Summary by Geography Type",
#      choose geography type = County.
#   4. Unzip and put the CSV in data/raw/. Any file name is fine.
#
# Units: the FCC counts LOCATIONS (Broadband Serviceable Locations), not
# households. That's why we compare it with ACS as a separate measure and
# never subtract one from the other.

library(tidyverse)

for (d in "data/processed") dir.create(d, showWarnings = FALSE, recursive = TRUE)

FCC_VINTAGE <- "June 30, 2026 (released November 24, 2026)"

csv <- list.files("data/raw", pattern = "\\.csv$", full.names = TRUE)
if (length(csv) != 1) stop("Put exactly one FCC summary CSV in data/raw/ (found ", length(csv), ")")

fcc_raw <- read_csv(csv, col_types = cols(.default = "c"))

# --- Inspect before filtering. The FCC has renamed values between releases, ---
# --- so these print-outs tell you what to put in the settings below.          ---
cat("\nColumns:\n"); print(names(fcc_raw))
for (col in intersect(c("area_data_type", "biz_res", "technology", "geography_type"), names(fcc_raw))) {
  cat("\n", col, ":\n", sep = ""); print(unique(fcc_raw[[col]]))
}

# --- Settings: edit to match the values printed above -------------------------
AREA_TYPE  <- "Total"          # all areas (not just Urban/Rural/Tribal)
BIZ_RES    <- "R"              # residential locations, closest match to households
TECHNOLOGY <- "All Wired"      # copper (DSL) + cable + fiber: matches ACS B28002_007
                               # (cable, fiber optic or DSL).
SPEED_COL  <- "speed_100_20"   # share of locations with >= 100/20 Mbps
# ------------------------------------------------------------------------------

needed <- c("geography_type", "geography_id", "area_data_type", "biz_res", "technology", "total_units", SPEED_COL)
missing <- setdiff(needed, names(fcc_raw))
if (length(missing)) stop("Missing columns: ", paste(missing, collapse = ", "),
                          ". Check the printed column names and update the script.")

fcc <- fcc_raw |>
  filter(
    geography_type == "County",           # file also has CBSAs etc. with 5-digit IDs
    str_starts(geography_id, "36"),       # New York
    nchar(geography_id) == 5,             # county FIPS
    area_data_type == AREA_TYPE,
    biz_res        == BIZ_RES,
    technology     == TECHNOLOGY
  ) |>
  transmute(
    GEOID        = geography_id,
    bsl_total    = as.numeric(total_units),
    wired_avail  = as.numeric(.data[[SPEED_COL]])
  )

# Some releases store shares as 0-1, others as 0-100. Normalize to 0-1.
if (max(fcc$wired_avail, na.rm = TRUE) > 1.5) fcc$wired_avail <- fcc$wired_avail / 100

if (nrow(fcc) != 62) stop("Expected 62 NY counties, got ", nrow(fcc),
                          ". Check AREA_TYPE / BIZ_RES / TECHNOLOGY against the printed values.")

fcc$fcc_vintage <- FCC_VINTAGE
write_csv(fcc, "data/processed/fcc_ny_counties.csv")
message("FCC done: 62 counties, vintage ", FCC_VINTAGE)
