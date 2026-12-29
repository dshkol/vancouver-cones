# Do the rebuilt ceilings reproduce the City's own July 2024 impact figures?
# Benchmark: council report 20240710 pspc1, Appendix G (one sheet per view): land affected,
# parcels, average change in potential building height counting view cones only.
suppressPackageStartupMessages({library(sf); library(data.table)})
CELL <- 12
rd <- function(f) st_make_valid(st_transform(st_read(f, quiet = TRUE), 26910))
pre <- rd("data/history/view-cones_20240203.geojson"); pre$id <- trimws(sub("-.*", "", pre$name))
now <- rd("data/view-cones.geojson"); now$id <- now$view_number
rc <- function(f) fread(f, colClasses = list(character = "cone"))
qe <- rc("data/qe_ceilings.csv")[, .(cone, lon = -123.11243625, lat = 49.24215615, z0, slope = slope)]
old <- rbind(rc("data/old_ceilings.csv")[, .(cone, lon, lat, z0, slope = slope_pct / 100)], qe)
cur <- rc("data/current_ceilings.csv")[, .(cone, lon, lat, z0, slope = slope_pct / 100)]
h <- cur[cone == "H"]; old <- rbind(old[cone != "H"], copy(h)[, cone := "H1"], cur[grepl("^27", cone)])  # unchanged cones
u24 <- copy(cur)[cone == "3.2.4", slope := qe[cone == "3.2.4", slope]]      # raised only in 2025
p <- rd("data/parcels.geojson"); all <- st_union(st_union(pre), st_union(now)); p <- p[lengths(st_intersects(p, all)) > 0, ]
bb <- st_bbox(all); g <- st_as_sf(expand.grid(x = seq(bb[1], bb[3], CELL), y = seq(bb[2], bb[4], CELL)), coords = c("x", "y"), crs = 26910)
hit <- st_intersects(g, p); on <- lengths(hit) > 0; g <- g[on, ]; pid <- vapply(hit[on], `[`, 1L, 1L); xy <- st_coordinates(g)
ceil <- function(cn, tab) { o <- st_coordinates(st_transform(st_as_sf(tab, coords = c("lon", "lat"), crs = 4326), 26910))
  h <- st_intersects(cn, g); m <- matrix(Inf, nrow(g), nrow(cn))              # one column per cone
  for (k in seq_len(nrow(cn))) { i <- h[[k]]; j <- match(cn$id[k], tab$cone)
    m[i, k] <- tab$z0[j] + tab$slope[j] * sqrt((xy[i, 1] - o[j, 1])^2 + (xy[i, 2] - o[j, 2])^2) }; m }
low <- function(m, keep) if (any(keep)) do.call(pmin, lapply(which(keep), function(k) m[, k])) else rep(Inf, nrow(m))
stopifnot(all(pre$id %in% old$cone), all(now$id %in% cur$cone))
mp <- ceil(pre, old); mn <- ceil(now, u24); b <- low(mp, TRUE | seq_len(ncol(mp)))
a <- pmin(low(mn, now$id != "28"), low(mp, pre$id == "12.2"))   # 12.2 stayed in 2024
V <- list(A = c("^A$", "^A$"), C = c("^C", "^$"), E1 = c("^E1$", "^$"), E2 = c("^E2", "^E$"), F = c("^F", "^$"), G = c("^G", "^G"), J = c("^J", "^J"),
  "12.1" = c("^12\\.1", "^$"), "3 lower" = c("^(3\\.1|3\\.2\\.4A)$", "^$"), "9" = c("^9", "^9"), "20" = c("^20", "^20"), "21" = c("^21", "^21"), "22" = c("^22", "^22"))
city <- fread("data/city_2024_impacts.csv", colClasses = list(character = "view"))
R <- rbindlist(lapply(names(V), function(v) {
  inp <- grepl(V[[v]][1], pre$id); inn <- grepl(V[[v]][2], now$id)
  mine <- low(mp, inp); sole <- low(mp, !inp); ch <- a - b
  own <- is.finite(mine) & mine < sole                                        # this view set the old limit
  k <- is.finite(ch) & ((own & ch > .5) | (low(mn, inn) <= a & ch < -.5))     # ... or its new cone lowers it
  still <- is.finite(low(mn, inn))                                            # under this view's new cone
  data.table(view = v, area_ha = sum(k) * CELL^2 / 1e4, n = uniqueN(pid[k]), change = mean(ch[k]), left_ha = sum(k & !still) * CELL^2 / 1e4, left_m = mean(ch[k & !still]), freed_ha = sum(own & !is.finite(a)) * CELL^2 / 1e4) }))
R <- merge(city, R, by = "view", sort = FALSE)
print(R[, .(view, city_ha = round(land_m2 / 1e4, 1), model_ha = round(area_ha, 1), also_uncovered_ha = round(freed_ha, 1), city_parcels = parcels, model_parcels = n,
            city_m = mean_change_m, model_m = round(change, 1), left_ha = round(left_ha, 1), left_m = round(left_m, 1), diff_m = round(change - mean_change_m, 1))])
gone <- R$view %in% c("C", "E1", "F", "12.1", "3 lower")     # nothing left of these views, so no doubt what was averaged
cat(sprintf("Views removed outright (5): RMSE %.1f m | views amended (8): RMSE %.1f m\n", R[gone, sqrt(mean((change - mean_change_m)^2))], R[!gone, sqrt(mean((change - mean_change_m)^2))]))
cat(sprintf("Amended views, only land that left the view: RMSE %.1f m\n", R[!gone, sqrt(mean((left_m - mean_change_m)^2))]))
cat(sprintf("Average height change, model minus City: mean %.1f m, RMSE %.1f m, correlation %.2f (13 views)\n", R[, mean(change - mean_change_m)], R[, sqrt(mean((change - mean_change_m)^2))], R[, cor(change, mean_change_m)]))
