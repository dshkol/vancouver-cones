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
Rscript 05_fit_ceilings.R
Rscript 06_apply_ceilings.R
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

**Heights.** The open data has no height limits, and a
[2022 FOI response](https://vancouver.ca/files/cov/2022-236-release.pdf) said
verifiable elevation data did not exist. However,
[FOI release 2024-113](https://vancouver.ca/files/cov/2024-113-release1.pdf)
includes a 2018 staff briefing describing a finished CAD and SketchUp dataset, plus
the surveyed Queen Elizabeth Park viewpoint elevation (124.60 m). See "Rebuilt
ceilings" below.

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

## Rebuilt ceilings: Queen Elizabeth Park (QE) cones

Each ceiling is modelled as a straight line rising from the viewpoint at 124.60 m.

- **3.2.1** is fitted to limits quoted in eight rezoning reports
  (`data/ceiling_calibration.csv`). Leave-one-out error: RMSE 1.5 m, maximum 2.9 m.
- **3.2.2, 3.2.3, 3.2.4** are read off the City's annotated 2016 photo, anchored on
  3.2.1. Two quoted limits not used in the fit are missed by 0.4 m (3.1) and
  4.1 m (3.2.3). There is no independent check on 3.2.2 or 3.2.4, and 3.2.4 was
  amended in 2025, after the photo.

Judgement calls in the calibration data:

- 1450 W Georgia: the report quotes a 146.5 m limit but also says a 149.9 m tower
  extends 18 m into the cone. Only the second fits a height above grade (131.9 m),
  so that is used. Uncorrected, this site is a 16 m outlier.
- 1445 W Georgia: the report misnames the cone that the tower enters.
- 904 Davie: the limit comes from a search extract; the report itself was not read.

Of the 230 released sites still under a QE cone, 227 have a modelled ceiling. It
leaves 115 m or less at 74 sites, 115-137 m at 83, and more than 137.2 m (the
discretionary downtown maximum) at 70.

**Were the repealed cones binding?** Not always. At all four sites where reports
quote both, the Granville Bridge cones sat about 7 to 21 m above the QE ceiling. Their
repeal adds nothing there unless a project qualifies to exceed the QE cone under the
Higher Buildings Policy. Of the 227 sites, 29 were covered only by those cones.

## Planned design

1. Rebuild the ceilings of the repealed and reshaped cones the same way, to get the
   height each site actually gained (QE cones done).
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
