# New York broadband: availability vs. adoption

Which New York counties have the wires but not the subscribers, and which don't have the wires at all?

This project compares **fixed broadband availability** from the FCC National Broadband Map with **household broadband subscriptions** from the American Community Survey for all 62 New York counties. It then sorts counties into four groups:

| Group | Availability | Adoption | What it suggests |
|---|---|---|---|
| Connected | high | high | — |
| Adoption gap | high | low | Affordability, devices, digital skills (digital-equity programs) |
| Infrastructure gap | low | high | Network build-out |
| Double gap | low | low | Both |

![Scatter plot of New York's 62 counties: wired availability vs. household subscription](output/scatter_availability_vs_adoption.png)

**Map:** https://emilbastien.github.io/ny-broadband-gap/

## Data

| Measure | Source | Definition |
|---|---|---|
| Availability | FCC National Broadband Map, Fixed Broadband Summary by Geography Type (as of June 30, 2026; released November 24, 2026) | Share of residential broadband serviceable locations with wired service at ≥100/20 Mbps |
| Adoption | ACS 2020–2024 5-year, table B28002 | Households with cable, fiber or DSL (B28002_007) ÷ total households (B28002_001) |

## Method notes and limitations

- **Different units.** The FCC counts *locations*; the ACS counts *households*. The two rates are compared side by side, not subtracted as if they were the same thing.
- **Wired only, on both sides.** B28002_004 ("broadband of any type") is not used because it includes households whose only connection is a cellular data plan. That would overstate adoption where wired service is weakest.
- **Different time periods.** ACS 5-year estimates pool survey responses from 2020–2024; the FCC data is a point-in-time snapshot. The Affordable Connectivity Program ended in mid-2024, inside the ACS window, so its effect on adoption is not isolated here.
- **Provider-reported availability.** FCC availability is reported by providers and can overstate real coverage, though it is subject to a challenge process.
- **Small counties.** ACS margins of error are large for low-population counties (e.g., Hamilton). These are flagged as low reliability on the map and in the table.
- **Relative groups.** Groups are split at the median county, so "low" means below the typical New York county, not below a policy target.
- **County level hides a lot.** A county with a dense city and rural hinterland averages them together. Tract-level analysis is a natural next step.

## Reproduce

1. Install R (and RStudio if you like). Open `ny-broadband-gap.Rproj`.
2. Run `R/00_setup.R` once with your [Census API key](https://api.census.gov/data/key_signup.html), then restart R.
3. Download the FCC county summary CSV (instructions at the top of `R/02_fcc.R`) into `data/raw/`.
4. Run `run_all.R`.

Outputs: `output/scatter_availability_vs_adoption.png`, `output/ny_broadband_gap_table.csv`, `docs/index.html` (the map).

### Mapbox token

`04_map.R` uses Mapbox if `MAPBOX_PUBLIC_TOKEN` is set in your `.Renviron`, otherwise a free MapLibre basemap. This project uses a MapLibre basemap.

## Structure

```
R/00_setup.R      packages + API key (run once)
R/01_acs.R        ACS B28002 → adoption rate, margins of error
R/02_fcc.R        FCC BDC summary → availability rate
R/03_analysis.R   join, four groups, scatter plot, table
R/04_map.R        interactive map → docs/index.html
```
