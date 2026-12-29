# Which sites did the view cone amendments release?
# Before: Feb 2024 (38 cones). After: current file (24 cones). The public dataset
# was not updated until after Aug 2025, so this pools the 2024, 2025 and 2026
# amendments. Footprints only: changes in cone HEIGHT are invisible here.
suppressPackageStartupMessages({library(sf); library(data.table)})
COVER <- 0.10   # a site counts as covered if at least 10% of its area is in a cone

rd <- function(f) st_make_valid(st_transform(st_read(f, quiet = TRUE), 26910))
pre  <- rd("data/history/view-cones_20240203.geojson"); pre$id <- pre$name
post <- rd("data/view-cones.geojson");                  post$id <- post$view_number
is_qe <- function(id) grepl("^3\\.", id)  # Queen Elizabeth Park cones

parcels <- rd("data/parcels.geojson")
parcels$area <- as.numeric(st_area(parcels))

covered <- function(cones) {              # covered m2 per parcel polygon
  u <- st_sf(geometry = st_union(cones)); out <- numeric(nrow(parcels))
  hit <- which(lengths(st_intersects(parcels, u)) > 0)
  x <- suppressWarnings(st_intersection(
    st_sf(i = hit, geometry = st_geometry(parcels)[hit]), u))
  a <- data.table(i = x$i, a = as.numeric(st_area(x)))[, .(a = sum(a)), by = i]
  out[a$i] <- a$a; out
}
s <- data.table(tax_coord = parcels$tax_coord, area = parcels$area,
  pre_oth = covered(pre[!is_qe(pre$id), ]),   pre_qe  = covered(pre[is_qe(pre$id), ]),
  post_oth = covered(post[!is_qe(post$id), ]), post_qe = covered(post[is_qe(post$id), ]))
s <- s[, lapply(.SD, sum), by = tax_coord]
v <- c("pre_oth", "pre_qe", "post_oth", "post_qe")
s[, (v) := lapply(.SD, function(x) x / area >= COVER), .SDcols = v]

tax <- fread("data/tax26.csv", sep = ";",
             colClasses = list(character = c("land_coordinate", "folio")))
val <- tax[, .(land = sum(as.numeric(current_land_value), na.rm = TRUE),
               prev = sum(as.numeric(previous_land_value), na.rm = TRUE),
               strata = any(legal_type == "STRATA"),
               built = suppressWarnings(max(as.numeric(year_built), na.rm = TRUE)),
               zc = zoning_classification[1], zd = zoning_district[1]), by = land_coordinate]
d <- merge(s, val, by.x = "tax_coord", by.y = "land_coordinate")
# One row per piece of land: air parcels and similar share a polygon, so merge them.
xy <- st_coordinates(st_centroid(st_geometry(parcels)))
at <- data.table(tax_coord = parcels$tax_coord, x = xy[, 1], y = xy[, 2])[!duplicated(tax_coord)]
d <- merge(d, at, by = "tax_coord"); n0 <- nrow(d)
d <- d[order(-land), .(tax_coord = tax_coord[1], pre_oth = any(pre_oth), pre_qe = any(pre_qe),
  post_oth = any(post_oth), post_qe = any(post_qe), land = sum(land), prev = sum(prev),
  strata = any(strata), built = max(built), zc = zc[1], zd = zd[1], x = x[1], y = y[1]),
  by = .(loc = paste(round(x), round(y)), area = round(area))]
cat("Stacked records merged:", n0 - nrow(d), "\n")
la <- rd("data/local_areas.geojson")
d[, la := la$name[st_nearest_feature(st_as_sf(d, coords = c("x", "y"), crs = 26910), la)]]
d[, downtown := la %in% c("Downtown", "West End")]
d[, status := fcase(
  !pre_oth & !pre_qe & !post_oth & !post_qe, "never covered",
  (pre_oth | pre_qe) & !post_oth & !post_qe, "released: no cone left",
  pre_oth & !post_oth & post_qe,             "released: only QE Park left",
  !pre_oth & !pre_qe,                        "newly covered",
  !pre_oth & post_oth,                       "gained a non-QE cone",
  default = "still covered")]
d[, multi := zc %in% c("Commercial", "Comprehensive Development", "Historical Area",
                       "Residential", "Residential Rental")]  # excludes R1-1, industrial
d[, soft := !strata & (!is.finite(built) | built < 1990)]     # plausible redevelopment
saveRDS(d, "data/reform.rds")

cat("All sites\n"); print(d[, .(sites = .N, land_bn = round(sum(land)/1e9, 1)), keyby = status])
for (m in c(1000, 1500, 2500)) { cat("\nMulti-unit/commercial zoning, site >=", m, "m2\n")
  print(d[multi & area >= m, .(sites = .N, soft = sum(soft), ha = round(sum(area)/1e4, 1),
                               land_bn = round(sum(land)/1e9, 1)), keyby = status]) }
rel <- d[multi & area >= 1500 & grepl("^released", status)]
cat("\nReleased sites >=1500 m2 by zone\n"); print(rel[, .N, by = .(zd)][order(-N)][1:12])

# Power for a two-group comparison of 2025->2026 roll changes. The spread comes from
# never-covered sites only, so this does not look at the reform's estimated effect.
cat("\nMinimum detectable effect (80% power, 5% level, independent sites)\n")
for (sf_ in c(FALSE, TRUE)) {
  p <- d[multi & area >= 1500 & land > 0 & prev > 0 & (!sf_ | soft)]
  p[, g := log(land / prev)]
  n0 <- p[status == "never covered", .N]; n1 <- p[grepl("^released", status), .N]
  x <- p[status == "never covered", g]; x <- pmin(pmax(x, quantile(x, .01)), quantile(x, .99))
  cat(sprintf("%s: released %d, never covered %d, sd %.3f, MDE %.1f%%\n",
              if (sf_) "soft sites" else "all sites", n1, n0, sd(x),
              100 * 2.8 * sd(x) * sqrt(1/n1 + 1/n0)))
}
