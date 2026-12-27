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
Rscript 03_reform_exposure.R
Rscript 04_reform_support.R
```

## Data

| Data | Source | In repo |
|---|---|---|
| View cone footprints (24, 2D) | [view-cones](https://opendata.vancouver.ca/explore/dataset/view-cones/), pulled 2026-12-27 | yes |
| View cones DWG (contents not yet inspected) | same | yes |
| View cones before the reform (38) and later snapshots | [Wayback Machine](https://web.archive.org/web/20240203085603/https://opendata.vancouver.ca/explore/dataset/view-cones/download?format=geojson) copies of the same dataset | yes, `data/history/` |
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

## Who did the reform release?

Compares February 2024 (38 cones) with the current file (24). Coordinates in the
public dataset did not change until after August 2025, so this pools the 2024, 2025
and 2026 amendments. A site counts as covered if at least 10% of its area is in a cone.

Sites of 1,500 m² or more, excluding R1-1, industrial and agricultural zoning:

| Status | Sites | "Soft" sites* |
|---|---|---|
| Released, no cone left | 68 | 37 |
| Released, only Queen Elizabeth Park cones left | 230 | 81 |
| Still under another cone | 989 | 473 |
| Gained a cone | 27 | 8 |
| Never covered | 2,111 | 1,081 |

\* Not strata, and built before 1990 or with no year recorded.

- Of the 298 released sites, 148 (63 soft) never touched the Cambie St or Creekside
  cones that were amended again in 2025-26, so they can be tied to 2024 alone.
- 120 released sites are downtown, against 202 downtown sites still covered.
- The smallest detectable effect on one-year assessed land value growth is about 5%
  downtown. That assumes independent sites, so the true figure is larger.
- Footprints only: cones whose height changed but whose outline did not are missed,
  so some "still covered" sites may also have gained height.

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
