# vancouver-cones

What do Vancouver's protected view cones implicitly cost? An early-stage attempt
to value the policy from the development capacity it forgoes.

**Status:** exploratory. There is no cost estimate yet.

## Run

Needs `curl` and R with `sf` and `data.table`.

```bash
./00_download.sh
Rscript 01_join_parcels.R
Rscript 02_edge_check.R
```

## Data

| Data | Source | In repo |
|---|---|---|
| View cone footprints (24, 2D) | [view-cones](https://opendata.vancouver.ca/explore/dataset/view-cones/), pulled 2026-12-27 | yes |
| View cones DWG (contents not yet inspected) | same | yes |
| Parcel polygons | [property-parcel-polygons](https://opendata.vancouver.ca/explore/dataset/property-parcel-polygons/) | downloaded |
| 2026 assessments | [property-tax-report](https://opendata.vancouver.ca/explore/dataset/property-tax-report/) | downloaded |

Earlier boundaries are listed in the City Archives:
[2012](https://searcharchives.vancouver.ca/open-data-catalogue-view-cones-may-2012),
[2015](https://searcharchives.vancouver.ca/open-data-catalogue-view-cones-october-2015),
[January 2020](https://searcharchives.vancouver.ca/open-data-catalogue-view-cones-january-2020).

**Gap: heights.** The GeoJSON has no height limits. In a
[2022 FOI response](https://vancouver.ca/files/cov/2022-236-release.pdf) the City
said verifiable elevation data does not exist. The
[Public Views Guidelines](https://guidelines.vancouver.ca/guidelines-public-views.pdf)
list origin points and view subjects without elevations.

## First look

About 14,500 sites (16%) touch a cone, representing $108B of $367B in assessed land
value. There is no clear jump in land value per m² at cone edges: -0.047 log
points within 75 m (SE 0.063).

This is not evidence that the cones are costless. Most edge parcels are low-rise,
where the ceiling probably does not bind; the comprehensive development sample is
small and noisy; and assessments are modelled values that may smooth over edges.

## Planned design

1. Rebuild each cone's height ceiling from origin point, ground elevation and
   sightline, and validate it against heights cited in rezoning reports.
2. Measure how much each cone binds: the ceiling against the height otherwise
   achievable on the site.
3. Use the July 2024 reform, which removed 14 views and amended others, as the main
   test, with the edge design as a cross-check. The Broadway Plan and other
   concurrent upzoning are the main confounders.
4. Convert lost buildable area to dollars using land value per buildable area.

This would measure the policy's cost, not willingness to pay for the views.

## Licence note

Contains information licensed under the
[Open Government Licence – Vancouver](https://opendata.vancouver.ca/pages/licence/).
