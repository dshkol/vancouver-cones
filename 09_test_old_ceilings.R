# Old-cone ceilings = eye height + slope x distance. Two tests that use nothing from the
# photo fit: height limits quoted in rezoning reports, and the measured roofs of the
# buildings that the July 2024 council report says set each cone's lower edge.
suppressPackageStartupMessages({library(sf); library(terra); library(data.table)})
Z <- fread("data/viewpoint_heights.csv", colClasses = list(character = "cone"))
P <- fread("data/photo_slopes.csv", colClasses = list(character = "cone"))
off <- data.table(cone = c("F1.1","F1.2","F1.3","G1.1","G1.2","H1","J1.1"),   # 2010 report
  rise = c(101.72,153.52,83.08,43.52,55.94,40.64,54.95) - c(28.85,28.85,28.85,5,5,6.5,7),
  run = c(1093,1794,1003,946.17,946.17,982.77,805.62))[, off_pct := 100 * rise / run]
z <- merge(Z[, .(cone, lon, lat, z0)], P[, .(cone, photo_pct = slope_pct)], by = "cone", all.x = TRUE)
z <- merge(z, off[, .(cone, off_pct)], by = "cone", all.x = TRUE)
z[, `:=`(slope_pct = fcoalesce(off_pct, photo_pct), slope_from = fifelse(is.na(off_pct), "photo", "2010 report"))]
# J1.1 is official and shares a photo with J1.2, so take only their difference from it
z[cone == "J1.2", `:=`(slope_pct = z[cone == "J1.1", off_pct - photo_pct] + photo_pct, slope_from = "2010 report + photo difference")]
z <- z[!is.na(slope_pct)]
fwrite(z[, .(cone, lon, lat, z0 = round(z0, 2), slope_pct = round(slope_pct, 3), slope_from)], "data/old_ceilings.csv")
cat("Photo minus official slope (pct points)\n"); print(z[!is.na(off_pct) & !is.na(photo_pct), .(cone, diff = round(photo_pct - off_pct, 2))])

sp <- function(d) st_transform(st_as_sf(d, coords = c("lon", "lat"), crs = 4326), 26910)
con <- st_transform(st_read("data/contours1m.geojson", quiet = TRUE,
  wkt_filter = "POLYGON((-123.14 49.27,-123.14 49.295,-123.11 49.295,-123.11 49.27,-123.14 49.27))"), 26910)
grade <- function(pt) vapply(seq_len(nrow(pt)), function(i) {
  n <- con[st_is_within_distance(pt[i, ], con, 120)[[1]], ]; a <- as.numeric(st_distance(pt[i, ], n))
  o <- head(order(a), 4); w <- 1 / pmax(a[o], .5)^2; sum(w * n$elevation[o]) / sum(w) }, 0)
q <- fread("data/old_cone_limits.csv", colClasses = list(character = "cone")); qs <- sp(q)
i <- match(q$cone, z$cone); q[, dist := as.numeric(st_distance(qs, sp(z)[i, ], by_element = TRUE))]
q[, `:=`(quoted = limit_m + ifelse(grepl("^geodetic", datum), 0, grade(qs)), model = z$z0[i] + z$slope_pct[i] / 100 * dist)]
q[, err := model - quoted]; cat("\nTest 1: quoted limits (geodetic m)\n")
print(q[, .(site, cone, dist = round(dist), quoted = round(quoted, 1), model = round(model, 1), err = round(err, 1))])

b <- fread("data/reference_buildings.csv", colClasses = list(character = "cone")); bs <- sp(b)
# 607 Granville (9.1) and 700 W Georgia (9.2.1) have no match in the City's address file.
box <- st_as_text(st_as_sfc(st_bbox(st_transform(st_buffer(bs, 200), 4326))))
pc <- st_transform(st_read("data/parcels.geojson", quiet = TRUE, wkt_filter = box), 26910)
setGDALconfig("GDAL_HTTP_TIMEOUT", "20"); setGDALconfig("GDAL_DISABLE_READDIR_ON_OPEN", "EMPTY_DIR")
dsm <- rast("/vsicurl/https://canelevation-dem.s3.ca-central-1.amazonaws.com/hrdem-mosaic-1m/2_3-mosaic-1m-dsm.tif")
R <- rbindlist(lapply(seq_len(nrow(b)), function(k) {
  h <- unlist(st_intersects(bs[k, ], pc)); if (!length(h)) return(NULL)
  g <- st_union(pc[h, ]); gv <- project(vect(g), crs(dsm)); v <- values(mask(crop(dsm, gv), gv))[, 1]; v <- v[is.finite(v)]
  up <- v[v > min(v) + .7 * (quantile(v, .995) - min(v))]; tb <- table(round(up)); r <- z[cone == b$cone[k]]
  d <- as.numeric(st_distance(bs[k, ], sp(r)))
  data.table(cone = b$cone[k], building = b$building[k], dist = round(d), main_roof = as.numeric(names(tb)[which.max(tb)]),
             top = round(quantile(v, .995), 1), model = round(r$z0 + r$slope_pct / 100 * d, 1)) }))
R[, `:=`(vs_roof = round(model - main_roof, 1), vs_top = round(model - top, 1))]
cat("\nTest 2: reference-building roofs (geodetic m)\n"); print(R)
cat(sprintf("\nQuoted limits: RMSE %.1f m, mean %.1f, worst %.1f (n=%d)\n", sqrt(mean(q$err^2)), mean(q$err), q$err[which.max(abs(q$err))], nrow(q)))
