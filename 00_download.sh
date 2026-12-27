#!/usr/bin/env bash
# Fetch parcels, 1 m contours and the 2026 assessment roll from Vancouver Open Data (~230 MB).
# The small view cone files are committed; pass --refresh-cones to re-pull them.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p data
U=https://opendata.vancouver.ca/api/explore/v2.1/catalog/datasets

get() { # get <output> <curl args...>
  local out=$1; shift
  curl -fsSL --retry 3 "$@" -o "data/$out.part" && mv "data/$out.part" "data/$out"
}

pids=()
get parcels.geojson "$U/property-parcel-polygons/exports/geojson" & pids+=($!)
get contours1m.geojson "$U/elevation-contour-lines-1-metre-contours/exports/geojson" & pids+=($!)
get tax26.csv -G "$U/property-tax-report/exports/csv" \
  --data-urlencode "where=report_year='2026'" \
  --data-urlencode "select=pid,legal_type,folio,land_coordinate,zoning_district,zoning_classification,current_land_value,current_improvement_value,previous_land_value,year_built,neighbourhood_code,report_year" & pids+=($!)
if [[ "${1:-}" == "--refresh-cones" ]]; then
  get view-cones.geojson "$U/view-cones/exports/geojson" & pids+=($!)
  get view_cones.dwg "$U/view-cones/alternative_exports/view_conesdwg" & pids+=($!)
fi
for p in "${pids[@]}"; do wait "$p"; done
ls -lh data
