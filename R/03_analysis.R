# 03_analysis.R
# Join availability (FCC) and adoption (ACS); sort counties into four groups.
#
#   High availability, low adoption  -> "Adoption gap": the network is there,
#                                        households aren't on it (affordability,
#                                        skills, devices). Digital-equity tools.
#   Low availability                 -> "Infrastructure gap": build the network.
#   Both low                         -> "Double gap".
#   Both high                        -> "Connected".
#
# Split points:
#   Availability: 90%. Most counties sit between 90% and 100%, so a median split
#   labels a county at 94% "low availability", which isn't meaningful. Under 90%
#   means more than 1 in 10 residential locations lack wired 100/20 service.
#   Adoption: the statewide household rate (all NY households pooled).

library(tidyverse)
library(sf)
library(ggrepel)
library(scales)

for (d in c("data/processed", "output")) dir.create(d, showWarnings = FALSE, recursive = TRUE)

acs <- st_read("data/processed/acs_ny_counties.geojson", quiet = TRUE)
fcc <- read_csv("data/processed/fcc_ny_counties.csv", col_types = cols(GEOID = "c"))

df <- acs |>
  inner_join(fcc, by = "GEOID")
stopifnot(nrow(df) == 62)

AVAIL_CUT <- 0.90
state_adopt <- sum(df$hh_total * df$wired_adopt) / sum(df$hh_total)
med_avail <- AVAIL_CUT
med_adopt <- state_adopt

df <- df |>
  mutate(
    group = case_when(
      wired_avail >= med_avail & wired_adopt <  med_adopt ~ "Adoption gap",
      wired_avail <  med_avail & wired_adopt >= med_adopt ~ "Infrastructure gap",
      wired_avail <  med_avail & wired_adopt <  med_adopt ~ "Double gap",
      TRUE                                                ~ "Connected"
    ),
    # Distance between the two rates (different units, so a rough indicator only)
    avail_minus_adopt = wired_avail - wired_adopt
  )

st_write(df, "data/processed/ny_broadband_gap.geojson", delete_dsn = TRUE, quiet = TRUE)
df |> st_drop_geometry() |> arrange(group, desc(avail_minus_adopt)) |>
  write_csv("output/ny_broadband_gap_table.csv")

# --- Summary for the write-up --------------------------------------------------
cat("\nSplits: availability", percent(AVAIL_CUT), "| adoption (statewide)", percent(state_adopt, 0.1), "\n\n")

# Headline: where do households WITHOUT a wired subscription live?
hl <- df |> st_drop_geometry() |> mutate(no_wired = hh_total * (1 - wired_adopt))
tot <- sum(hl$no_wired)
cat("Households without a cable/fiber/DSL subscription:", comma(tot), "\n")
cat("  share living in counties where >=90% of locations have wired 100/20:",
    percent(sum(hl$no_wired[hl$wired_avail >= 0.90]) / tot, 0.1), "\n")
cat("  share living in counties where >=95% of locations have wired 100/20:",
    percent(sum(hl$no_wired[hl$wired_avail >= 0.95]) / tot, 0.1), "\n")
cat("  share in the five NYC boroughs:",
    percent(sum(hl$no_wired[hl$GEOID %in% c("36005","36047","36061","36081","36085")]) / tot, 0.1), "\n")
cat("\nLocations per household (seasonal/vacation homes inflate FCC denominators):\n")
hl |> mutate(loc_per_hh = bsl_total / hh_total) |> slice_max(loc_per_hh, n = 6) |>
  select(county, loc_per_hh) |> print()
cat("\n")
df |> st_drop_geometry() |> count(group) |> print()
cat("\nCorrelation (availability vs adoption):",
    round(cor(df$wired_avail, df$wired_adopt), 2), "\n")
cat("\nLargest availability-adoption distance:\n")
df |> st_drop_geometry() |> slice_max(avail_minus_adopt, n = 8) |>
  select(county, wired_avail, wired_adopt, reliability, group) |> print()

# --- Scatter plot --------------------------------------------------------------
group_cols <- c("Connected" = "#4C78A8", "Adoption gap" = "#E45756",
                "Infrastructure gap" = "#F2A541", "Double gap" = "#7A5195")

p <- ggplot(st_drop_geometry(df), aes(wired_avail, wired_adopt, color = group)) +
  geom_vline(xintercept = med_avail, linetype = "dashed", color = "grey60") +
  geom_hline(yintercept = med_adopt, linetype = "dashed", color = "grey60") +
  geom_errorbar(aes(ymin = wired_adopt - wired_adopt_moe,
                    ymax = wired_adopt + wired_adopt_moe), width = 0, alpha = 0.35) +
  geom_point(aes(size = hh_total), alpha = 0.85) +
  geom_text_repel(aes(label = county), size = 2.8, max.overlaps = 15, show.legend = FALSE) +
  scale_x_continuous(labels = percent_format(1)) +
  scale_y_continuous(labels = percent_format(1)) +
  scale_color_manual(values = group_cols, name = NULL) +
  scale_size_area(max_size = 9, guide = "none") +
  labs(
    title    = "Most of New York's broadband gap is about adoption, not wires",
    subtitle = "62 counties. Dashed lines: 90% availability; statewide adoption rate. Bars: ACS 90% margin of error. Dot size: households.",
    x = "Residential locations with wired 100/20 Mbps service available (FCC)",
    y = "Households subscribing to cable, fiber or DSL (ACS)",
    caption = paste0("Sources: FCC National Broadband Map (", unique(df$fcc_vintage),
                     "); ACS 2020-2024 5-year, table B28002.")
  ) +
  theme_minimal(base_size = 11) +
  theme(legend.position = "top", plot.title = element_text(face = "bold"))

ggsave("output/scatter_availability_vs_adoption.png", p, width = 9, height = 7, dpi = 200, bg = "white")
message("Saved output/scatter_availability_vs_adoption.png and output/ny_broadband_gap_table.csv")
