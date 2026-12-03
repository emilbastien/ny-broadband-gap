# 00_setup.R
# Run once. Installs packages and stores your Census API key.
#
# 1. Get a free Census API key: https://api.census.gov/data/key_signup.html
# 2. Paste it below, run this file once, then restart R.

pkgs <- c("tidycensus", "tidyverse", "sf", "mapgl", "htmlwidgets", "scales", "ggrepel")
new <- pkgs[!pkgs %in% installed.packages()[, "Package"]]
if (length(new)) install.packages(new)

# Writes the key to your ~/.Renviron (NOT to this project, so it never ends up on GitHub)
tidycensus::census_api_key("4ad46179d413b21a6c7b97c3cee92b06d20054ca", install = TRUE, overwrite = TRUE)

# Optional: Mapbox public token for the basemap (see README, "Mapbox token").
# If you skip this, 04_map.R falls back to a free MapLibre basemap.
# usethis::edit_r_environ()  # then add a line:  MAPBOX_PUBLIC_TOKEN=pk.xxxxx
