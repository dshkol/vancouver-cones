#!/usr/bin/env bash
# Fetch parcels, 1 m contours and the 2026 assessment roll from Vancouver Open Data (~230 MB).
# The small view cone files are committed; pass --refresh-cones to re-pull them.
# Also fetches the City's annotated photos (FOI release 2024-113) and terrain tiles used
# by 08_match_photos.R, and the current view photos used by 12_current_ceilings.R.
# Needs pdfimages (poppler), and sips (macOS) or magick to convert JPEGs.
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
get local_areas.geojson "$U/local-area-boundary/exports/geojson" & pids+=($!)
get tax26.csv -G "$U/property-tax-report/exports/csv" \
  --data-urlencode "where=report_year='2026'" \
  --data-urlencode "select=pid,legal_type,folio,land_coordinate,zoning_district,zoning_classification,current_land_value,current_improvement_value,previous_land_value,year_built,neighbourhood_code,report_year" & pids+=($!)
photos() {
  mkdir -p data/photos
  get foi-2024-113.pdf "https://web.archive.org/web/2026id_/https://vancouver.ca/files/cov/2024-113-release1.pdf"
  printf '%s\n' 3 $(seq 41 80) | xargs -P 4 -I{} bash -c \
    'pdfimages -png -f {} -l {} data/foi-2024-113.pdf "data/photos/p$(printf %02d {})"'
  find data/photos -name "p*.png" ! -name "*-000.png" -delete   # logos and masks
}
current_photos() { # one at a time: the archive limits bursts
  mkdir -p data/photos_current
  local f n
  for f in cambie-street-view-9.png cambie-street-view-photo-9.2.png clinton-park-view.jpg qe-view-cone-3.jpg \
    view-cone-{10,20,21,22,27.1,27.2,3.2.1.,a,b1,b2,d,e,g1,g2,h,j-1-and-2,qe-3.2.4}.jpg; do
    n=data/photos_current/${f%.*}
    [[ -s $n.png ]] && continue
    curl -fsSL --compressed --retry 3 --retry-delay 5 -o "$n.part" \
      "https://web.archive.org/web/2026id_/https://vancouver.ca/images/cov/content/$f"
    if [[ $f == *.png ]]; then mv "$n.part" "$n.png"
    elif command -v sips >/dev/null; then sips -s format png "$n.part" --out "$n.png" >/dev/null && rm "$n.part"
    else magick "jpg:$n.part" "$n.png" && rm "$n.part"; fi
    sleep 1.5
  done
}
tiles() {
  mkdir -p data/tiles
  for x in $(seq 320 328); do for y in $(seq 692 700); do
    echo "https://s3.amazonaws.com/elevation-tiles-prod/terrarium/11/$x/$y.png -o data/tiles/$x-$y.png"
  done; done | xargs -P 8 -n 3 curl -fsS --retry 3
}
photos & pids+=($!)
current_photos & pids+=($!)
tiles & pids+=($!)
if [[ "${1:-}" == "--refresh-cones" ]]; then
  get view-cones.geojson "$U/view-cones/exports/geojson" & pids+=($!)
  get view_cones.dwg "$U/view-cones/alternative_exports/view_conesdwg" & pids+=($!)
fi
for p in "${pids[@]}"; do wait "$p"; done
ls -lh data
