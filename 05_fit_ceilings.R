# Calibrate Queen Elizabeth Park ceilings: geodetic ceiling = Z0 + k * distance.
# Z0 = 124.60 m is the surveyed viewpoint elevation in City FOI release 2024-113.
suppressPackageStartupMessages({library(sf); library(data.table)})
Z0 <- 124.60
cal <- fread("data/ceiling_calibration.csv")
parcels <- st_read("data/parcels.geojson", quiet = TRUE)
# 888 W Broadway: the limit is quoted at the NE corner, so use that corner.
b <- st_coordinates(st_geometry(parcels[which(parcels$tax_coord == "65015306"), ]))
ne <- b[which.max((b[, 1] - mean(b[, 1])) * cos(49.26*pi/180) + (b[, 2] - mean(b[, 2]))), 1:2]
cal[site == "broadway888", c("lon", "lat") := list(ne[1], ne[2])]
utm <- function(x) st_transform(x, 26910)
pt <- utm(st_as_sf(cal, coords = c("lon", "lat"), crs = 4326))
origin <- utm(st_sfc(st_point(c(-123.11243625254127, 49.242156152884434)), crs = 4326))
con <- utm(st_read("data/contours1m.geojson", quiet = TRUE))
con <- con[lengths(st_is_within_distance(con, pt, 150)) > 0, ]
D <- matrix(as.numeric(st_distance(pt, con)), nrow(pt))
ground <- sapply(seq_len(nrow(pt)), function(i) {     # inverse-distance, nearest 4 contours
  o <- order(D[i, ])[1:4]; w <- 1 / pmax(D[i, o], .5)^2; sum(w * con$elevation[o]) / sum(w) })
relief <- sapply(seq_len(nrow(pt)), function(i) diff(range(con$elevation[D[i, ] <= 25])))
cal[, `:=`(ground = ground, relief = relief, dist = as.numeric(st_distance(pt, origin)))]
cal[, ceiling := ground + limit_m][, k := (ceiling - Z0) / dist]
print(cal[, .(site, cone, limit_m, dist = round(dist), ground = round(ground, 1), relief,
              ceiling = round(ceiling, 1), slope_pct = round(100 * k, 3))])
f <- cal[cone == "3.2.1"]
f[, loo := sapply(.I, function(i) { x <- f[-i]; Z0 + dist[i] * x[, sum(dist * (ceiling - Z0)) / sum(dist^2)] })]
f[, loo_err := round(loo - ceiling, 1)]
print(f[, .(site, ceiling = round(ceiling, 1), predicted = round(loo, 1), loo_err)])
cat(sprintf("3.2.1 slope %.3f%%, leave-one-out RMSE %.1f m, max %.1f m\n",
  100 * f[, sum(dist * (ceiling - Z0)) / sum(dist^2)], f[, sqrt(mean(loo_err^2))], f[, max(abs(loo_err))]))
m <- lm(ceiling ~ dist, f); cat("free intercept fit:", round(coef(m), 4), " (surveyed viewpoint 124.60)\n")

# Other cones: read ceiling lines off the City's annotated 2016 photo (FOI 2024-113,
# PDF p. 3, rendered 3600 px wide). Side edges give the focal length; 3.2.1 anchors
# the vertical. 3.2.3 and 3.1 have stated limits that are NOT used here, as a test.
px <- c(255.5, 1112, 1387.5, 2326.5, 3331.5)      # columns of the cone side edges
ed <- rbind(c(-123.13963374, 49.29500976), c(-123.12462852, 49.29735224),
            c(-123.11874663, 49.29145445), c(-123.10325172, 49.29126418),
            c(-123.08716852, 49.28877338))        # matching far corners, west to east
e <- st_coordinates(utm(st_sfc(lapply(1:5, function(i) st_point(ed[i, ])), crs = 4326)))
o <- st_coordinates(origin); az <- atan2(e[, 1] - o[1], e[, 2] - o[2])
fit <- nls(px ~ x0 + f * tan(az - a0), start = list(x0 = 1800, f = 4300, a0 = 0),
           control = nls.control(warnOnly = TRUE, maxiter = 200))
rng <- diff(range(residuals(fit))); f_px <- coef(fit)[["f"]]
cat(sprintf("\nPhoto focal length %.0f px; edge misfit range %.1f px\n", f_px, rng))
row <- c("3.2.1" = 460, "3.2.2" = 427, "3.2.3" = 472.5, "3.2.4" = 512.5, "3.1" = 564.5,
         "3.2.4A" = 556)   # 3.2.4A was removed in 2024; no quoted limit to test it against
k1 <- f[, sum(dist * (ceiling - Z0)) / sum(dist^2)]
slope <- k1 + (row[["3.2.1"]] - row) / f_px
print(round(100 * slope, 3))
chk <- cal[cone %in% c("3.2.3", "3.1")][, pred := Z0 + slope[cone] * dist]
print(chk[, .(site, cone, ceiling = round(ceiling, 1), photo_pred = round(pred, 1), err = round(pred - ceiling, 1))])
fwrite(data.table(cone = names(slope), z0 = Z0, slope = slope), "data/qe_ceilings.csv")
