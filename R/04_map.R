# 04_map.R
# Interactive map with mapgl (Mapbox GL JS from R). Saves docs/index.html,
# which GitHub Pages serves as the public map.

library(tidyverse)
library(sf)
library(mapgl)
library(htmlwidgets)

for (d in "docs") dir.create(d, showWarnings = FALSE, recursive = TRUE)

df <- st_read("data/processed/ny_broadband_gap.geojson", quiet = TRUE) |>
  st_transform(4326) |>
  mutate(
    popup = paste0(
      "<strong>", county, " County</strong><br>",
      "Wired 100/20 available: ", scales::percent(wired_avail, 0.1), "<br>",
      "Households subscribing (cable/fiber/DSL): ", scales::percent(wired_adopt, 0.1),
      " &plusmn; ", scales::percent(wired_adopt_moe, 0.1), "<br>",
      "Group: <strong>", group, "</strong>",
      ifelse(reliability == "low", "<br><em>Small sample: treat with caution</em>", "")
    )
  )

groups <- c("Connected", "Adoption gap", "Infrastructure gap", "Double gap")
cols   <- c("#4C78A8", "#E45756", "#F2A541", "#7A5195")

# Use Mapbox if a public token is set; otherwise free MapLibre basemap.
token <- Sys.getenv("MAPBOX_PUBLIC_TOKEN")
base  <- if (nzchar(token)) {
  mapboxgl(style = mapbox_style("light"), bounds = df, access_token = token)
} else {
  message("No MAPBOX_PUBLIC_TOKEN found: using MapLibre basemap instead.")
  maplibre(style = carto_style("positron"), bounds = df)
}

m <- base |>
  add_fill_layer(
    id = "Gap type",
    source = df,
    fill_color = match_expr("group", values = groups, stops = cols),
    fill_opacity = 0.75,
    fill_outline_color = "#ffffff",
    popup = "popup",
    tooltip = "county"
  ) |>
  add_fill_layer(
    id = "Adoption rate",
    source = df,
    fill_color = interpolate(
      column = "wired_adopt",
      values = c(min(df$wired_adopt), median(df$wired_adopt), max(df$wired_adopt)),
      stops  = c("#f7fbff", "#6baed6", "#08306b")
    ),
    fill_opacity = 0.8,
    fill_outline_color = "#ffffff",
    popup = "popup",
    tooltip = "county",
    visibility = "none"
  ) |>
  add_categorical_legend(legend_title = "Gap type", values = groups, colors = cols) |>
  add_layers_control(collapsible = TRUE)

saveWidget(m, "docs/index.html", selfcontained = TRUE,
           title = "New York broadband: availability vs. adoption")
message("Saved docs/index.html - open it in a browser to check before pushing.")
