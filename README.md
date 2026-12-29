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

About 14,300 sites (15%) touch a cone, representing $108B of $367B in assessed land
value. There is no clear jump in land value per m² at cone edges: -0.039 log
points within 75 m (SE 0.060).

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
| Released, no cone left | 62 | 35 |
| Released, only Queen Elizabeth Park cones left | 174 | 73 |
| Still under another cone | 866 | 452 |
| Gained a cone | 20 | 8 |
| Never covered | 2,015 | 1,064 |

\* Not strata, and built before 1990 or with no year recorded.

- Of the 236 released sites, 129 (59 soft) never touched the Cambie St or Creekside
  cones that were amended again in 2025-26. Also excluding view 12.2, which was kept in
  July 2024 and removed later, 125 (56 soft) can be tied to July 2024 alone.
- 177 released sites are downtown (the Downtown and West End local areas), against 447
  downtown sites still covered.
- The smallest detectable effect on one-year assessed land value growth is about 3%
  downtown, or 5% for soft sites. That assumes independent sites, so the true figures
  are larger.
- **Correction (December 27, 2026):** earlier versions counted stacked records such as
  air parcels as separate sites (298 instead of 236 released), and defined downtown by
  a list of zones that included the south shore of False Creek and left out downtown CD-1 sites.
- Footprints only: cones whose height changed but whose outline did not are missed,
  so some "still covered" sites may also have gained height.

## Rebuilt ceilings: Queen Elizabeth Park (QE) cones

Each ceiling is modelled as a straight line rising from the viewpoint at 124.60 m.

- **3.2.1** is fitted to limits quoted in eight rezoning reports
  (`data/ceiling_calibration.csv`). Leave-one-out error: RMSE 1.5 m, maximum 2.9 m.
- **3.2.2, 3.2.3, 3.2.4** are read off the City's annotated 2016 photo, anchored on
  3.2.1. Two quoted limits not used in the fit are missed by 0.4 m (3.1) and
  4.1 m (3.2.3). The 800 Granville rezoning drawings put 3.2.2 at 167.4 m; this model
  gives 174.3 m, so 3.2.2 may be about 7 m too high. 3.2.4 and 3.2.4A have no
  independent check, and 3.2.4 was amended in 2025, after the photo.

Judgement calls in the calibration data:

- 1450 W Georgia: the report quotes a 146.5 m limit but also says a 149.9 m tower
  extends 18 m into the cone. Only the second fits a height above grade (131.9 m),
  so that is used. Uncorrected, this site is a 16 m outlier.
- 1445 W Georgia: the report misnames the cone that the tower enters.
- 904 Davie: the limit comes from a search extract; the report itself was not read.

Of the 174 released sites still under a QE cone, 171 have a modelled ceiling. It
leaves 115 m or less at 60 sites, 115-137 m at 65, and more than 137.2 m (the
discretionary downtown maximum) at 46.

## Rebuilt ceilings: the old cones

The other pre-reform cones are read off the City's annotated 2016-18 photos in FOI
release 2024-113 (`07` to `09`). The cone's side edges give the focal length, and
matching the mountain skyline to a terrain model gives the horizon. Viewpoint heights
are City figures where published, otherwise the federal 1 m elevation model plus 1.5 m;
bridge viewpoints use the measured deck. F, G, H and J1.1 use the exact figures in the
[January 2011 council report](https://council.vancouver.ca/20110120/documents/penv5.pdf).

| Test | Result |
|---|---|
| Photo slope against the 2011 report (6 cones) | 0.05 to 0.28 points low for five; 0.51 high for J1.1. 0.3 points is 6 m at 2 km |
| Height limits quoted in rezoning documents (10) | RMSE 4.0 m; nine within 5.3 m, C1 8.1 m too high |
| Roofs of the buildings said to set the lower edge (7) | four within about 3 m; A 9 m low; E2.1 15 m high; J1.1 28 m low |

- The roof test is weaker than it looks: "roof" may or may not include the penthouse.
  For J1.1 the 2011 report and the 2024 report's reference tower simply disagree.
- The 1300 Richards limit does not say whether B1 or C1 sets it. B1 fits (0.5 m).
- The search windows for the photo matching were set by eye, and the choice between the
  two sky detectors was made after seeing early results against known limits. The
  viewpoint heights were also corrected after the bridge cones missed by 33-40 m.
  So the quoted limits are not a fully blind test.
- The new (post-2024) 9.1 is a different cone, so the 400 ft limit quoted for 800
  Granville is not used.

## Height freed at released sites

Old lowest ceiling against new lowest ceiling, averaged over each site and capped at
137.2 m above grade (`10_height_gained.R`). The range shifts the photo slopes by -0.25
and +0.30 points.

| Freed more than 10 m | Sites | Range | Soft sites |
|---|---|---|---|
| Downtown (177 released) | 114 | 100-120 | 46 |
| All (236 released) | 171 | 157-177 | 78 |
| Downtown, capped at 91.4 m (base limit) | 43 | 34-57 | 23 |

- **Outside downtown the 137.2 m cap is not realistic** (zoning is usually far lower),
  so read those gains as ceiling removed, not buildable height.
- Even downtown this is ceiling removed. Zoning, shadow rules and density limits may
  stop a site from using it.
- At 56 of the 236 sites the lowest old ceiling was already a QE cone, most of which
  remain, so the reform freed little or nothing there.
- Granville Bridge cones did bind in places. They set the lowest old ceiling at 31
  released sites, and view 12.2 capped the 800 Granville proposal at 260 ft. An earlier
  version of this file suggested they rarely mattered.
- Of the 125 sites tied to July 2024 alone, 101 were freed by more than 10 m.

## First dollar estimate

`11_dollar_value.R` turns freed height into extra tower floors on soft downtown sites
and prices the floor area. **This is an upper-end screen, not a forecast.** It assumes
the cone was what limited each tower and that rezoning would allow the full height.

| Case | Soft sites gaining | Extra floor area (million sq ft) | Value at $85 per sq ft |
|---|---|---|---|
| Central | 38 | 3.6 | $304M |
| Old ceilings 0.25 points lower / 0.30 higher | 49 / 34 | 4.3 / 3.0 | $366M / $255M |
| Floor plate 510 / 697 m² (central 604) | 38 / 41 | 3.0 / 4.2 | $256M / $358M |
| Density capped at 10 FSR | 26 | 1.4 | $122M |
| Height capped at 91.4 m | 19 | 0.9 | $73M |

**The price matters more than the geometry.** The $85 is the rate the City charged
downtown in 2025 for heritage bonus density
([May 2026 report](https://council.vancouver.ca/20260505/documents/rr1.pdf)). The same
report recommends removing it because the Vancouver Charter no longer permits it, and
says the higher bonus rates are not supportable alongside the new amenity charge. The revenue and cost figures in the City's
[July 2026 consultant study](https://council.vancouver.ca/20260714/documents/r4.pdf)
imply these values for one extra sq ft, before land and after a 15% profit:

| Use | $ per sq ft | Central total |
|---|---|---|
| Office | below zero | $0 |
| Strata tower, 20% social housing | 17-25 | $75M |
| Rental tower, 20% below-market | 80-82 | about $290M |
| Strata tower, no social housing (hypothetical) | 239-273 | $915M |

- The same study found **no concrete tower scenario viable in 2026**. Today the freed
  height is mostly an option on a better market, so its cash value now may be near zero.
- The saleable share of floor area (85%, office 90%), one tower per 2,400 m² of site
  and 2.9 m floors are assumptions made here.
- The result is concentrated: ten sites hold about half of the extra floor area. At the
  median gaining site the new ceiling implies about 12 FSR.
- About 0.7 of the 3.6 million sq ft is on sites with no recorded building year, which
  "soft" includes and which may already be redeveloped. Another 0.3 is in heritage
  zones, where full towers are unlikely. (The two groups may overlap.)
- This covers only the height that was released. The cost of the cones still in place,
  which is the main question, is not estimated yet.

## Planned design

1. Rebuild the ceilings of the repealed and reshaped cones the same way, to get the
   height each site actually gained (done).
2. Measure how much each cone binds: the ceiling against the height otherwise
   achievable on the site.
3. Use the July 2024 reform, which removed 14 views and amended others, as the main
   test, with the edge design as a cross-check. The Broadway Plan and other
   concurrent upzoning are the main confounders.
4. Convert lost buildable area to dollars using land value per buildable area (first
   pass done for released height; the remaining cones are next).

This would measure the policy's cost, not willingness to pay for the views.

## Licence note

Contains information licensed under the
[Open Government Licence – Vancouver](https://opendata.vancouver.ca/pages/licence/).
