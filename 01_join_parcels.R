# Join view cone footprints to parcels and 2026 assessed land values.
# Output: data/d.rds, one row per tax coordinate.
suppressPackageStartupMessages({library(sf); library(data.table)})

read_utm <- function(f) st_transform(st_read(f, quiet = TRUE), 26910)
cones   <- read_utm("data/view-cones.geojson")
parcels <- st_make_valid(read_utm("data/parcels.geojson"))
tax <- fread("data/tax26.csv", sep = ";",
             colClasses = list(character = c("land_coordinate", "folio")))

# Strata lots share a land coordinate, so sum land value to the site.
values <- tax[, .(land   = sum(as.numeric(current_land_value), na.rm = TRUE),
                  strata = any(legal_type == "STRATA"),
                  zc     = zoning_classification[1]), by = land_coordinate]

pt <- st_point_on_surface(st_geometry(parcels))
u  <- st_union(cones)
geo <- data.table(
  tax_coord = parcels$tax_coord,
  area  = as.numeric(st_area(parcels)),
  inn   = lengths(st_intersects(pt, u)) > 0,      # representative point in a cone
  touch = lengths(st_intersects(parcels, cones)), # number of cones touched
  dist  = as.numeric(st_distance(pt, st_boundary(u))))

# Some tax coordinates have several polygons: sum area, take the first location.
geo <- geo[, .(area = sum(area), inn = inn[1], touch = max(touch),
               dist = dist[1], npoly = .N), by = tax_coord]

d <- merge(geo, values, by.x = "tax_coord", by.y = "land_coordinate")
d[, dist := dist * ifelse(inn, 1, -1)]  # signed metres to edge, positive = inside
d[, psm := land / area]
saveRDS(d, "data/d.rds")

cat(sprintf("sites %d | touching a cone %d (%.1f%%) | land $%.1fB, touching $%.1fB\n",
            nrow(d), d[touch > 0, .N], 100 * d[, mean(touch > 0)],
            d[, sum(land)] / 1e9, d[touch > 0, sum(land)] / 1e9))
