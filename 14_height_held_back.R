# What the cones in force now hold back on soft downtown sites: tower floor area possible with
# no cones, minus floor area possible under them. Same tower rules as 11; an upper-end screen.
suppressPackageStartupMessages({library(sf); library(terra); library(data.table)})
SQFT <- 10.7639; STOREY <- 2.9; PER_TOWER <- 2400; PODIUM <- 1.5; CELL <- 8
rd <- function(f) st_make_valid(st_transform(st_read(f, quiet = TRUE), 26910))
d <- readRDS("data/reform.rds")[multi & area >= 1500 & (post_oth | post_qe)]
now <- rd("data/view-cones.geojson"); C <- fread("data/current_ceilings.csv", colClasses = list(character = "cone"))
C <- C[match(now$view_number, cone)]; o <- st_coordinates(st_transform(st_as_sf(C, coords = c("lon", "lat"), crs = 4326), 26910))
p <- rd("data/parcels.geojson"); p <- p[which(p$tax_coord %in% d$tax_coord), ]; bb <- st_bbox(p)
g <- st_as_sf(expand.grid(x = seq(bb[1], bb[3], CELL), y = seq(bb[2], bb[4], CELL)), coords = c("x", "y"), crs = 26910)
h <- st_intersects(p, g); g <- g[unlist(h), ]; id <- rep(p$tax_coord, lengths(h)); xy <- st_coordinates(g)
# bare ground at 10 m, from the federal elevation model
if (!file.exists("data/ground10m.tif")) gdal_utils("warp", "/vsicurl/https://canelevation-dem.s3.ca-central-1.amazonaws.com/hrdem-mosaic-1m/2_3-mosaic-1m-dtm.tif", "data/ground10m.tif",
  options = c("-t_srs", "EPSG:26910", "-tr", "10", "10", "-r", "average", "-te", 483000, 5449000, 499000, 5463000))
G <- extract(rast("data/ground10m.tif"), xy)[, 1]
m <- matrix(Inf, nrow(g), nrow(now)); for (k in seq_len(nrow(now))) { i <- st_intersects(now[k, ], g)[[1]]
  m[i, k] <- C$z0[k] + C$slope_pct[k] / 100 * sqrt((xy[i, 1] - o[k, 1])^2 + (xy[i, 2] - o[k, 2])^2) }
m <- m - G; keep <- rowSums(is.finite(m)) >= 0 & is.finite(G); m <- m[keep, ]; id <- id[keep]; dist <- NULL
info <- d[match(unique(id), tax_coord), .(id = tax_coord, area, soft, downtown, la, land, built, zd)]
ix <- split(seq_along(id), factor(id, info$id)); lowest <- function(m) do.call(pmin, lapply(seq_len(ncol(m)), function(k) m[, k]))
floors <- function(v, cap = 137.2, plate = 604, fsr = Inf) mapply(function(i, a) { t <- max(1, floor(a / PER_TOWER)); n <- max(1, round(t * plate / CELL^2))
  best <- mean(sort(pmin(pmax(v[i], 0), cap), decreasing = TRUE)[seq_len(min(n, length(i)))]); min(t * plate * floor(best / STOREY) + PODIUM * a, fsr * a) }, ix, info$area)
none <- rep(Inf, nrow(m)); cl <- lowest(m); S <- info$soft & info$downtown; msf <- function(x) sum(x) * SQFT / 1e6
held <- function(m, ...) pmax(floors(none, ...) - floors(lowest(m), ...), 0)
shift <- function(s) { q <- m; for (k in which(C$slope_from == "photo")) { i <- is.finite(q[, k]); q[i, k] <- q[i, k] + s / 100 * sqrt((xy[keep, 1][i] - o[k, 1])^2 + (xy[keep, 2][i] - o[k, 2])^2) }; q }
redraw <- function(id, s) { q <- m; k <- match(id, C$cone); i <- is.finite(q[, k])
  q[i, k] <- q[i, k] + (s - C$slope_pct[k]) / 100 * sqrt((xy[keep, 1][i] - o[k, 1])^2 + (xy[keep, 2][i] - o[k, 2])^2); q }
B <- held(m); info[, held := B]
cat("Covered sites modelled:", nrow(info), "| downtown", sum(info$downtown), "| downtown soft", sum(S), "\n\nFloor area held back, downtown soft sites\n")
runs <- list(Central = B, "Ceilings 0.25 points lower" = held(shift(-.25)), "Ceilings 0.30 points higher" = held(shift(.3)), "Floor plate 510" = held(m, plate = 510),
  "Floor plate 697" = held(m, plate = 697), "Height cap 91.4 m" = held(m, cap = 91.4), "Height cap 200 m (illustrative)" = held(m, cap = 200), "Density cap 10 FSR" = held(m, fsr = 10),
  "H as drawn since 2023 (5.28%)" = held(redraw("H", 5.281)), "Sites under 1 ha only" = B * (info$area < 1e4))
print(rbindlist(lapply(names(runs), function(n) { x <- runs[[n]][S]; data.table(case = n, sites = sum(x > 0), msf = round(msf(x), 2), usd21 = round(21 * msf(x)), usd85 = round(85 * msf(x)), usd256 = round(256 * msf(x))) })))
b <- info[S & held > 0][order(-held)]; cat(sprintf("Top 10 sites hold %.0f%% | no year recorded %.2f msf | nominal land value %.2f msf\n", 100 * b[1:min(10, .N), sum(held)] / b[, sum(held)], b[!is.finite(built), msf(held)], b[land / area < 1000, msf(held)]))
cat("\nPer cone, downtown soft sites: floor area freed if only that cone went (million sq ft)\n")
base <- floors(cl); base200 <- floors(cl, cap = 200)
W <- rbindlist(lapply(seq_len(ncol(m)), function(k) { v <- lowest(m[, -k]); r <- floors(v) - base; r2 <- floors(v, cap = 200) - base200
  data.table(cone = C$cone[k], sites_covered = sum(vapply(ix[S], function(i) any(is.finite(m[i, k])), TRUE)), sites_gaining = sum(r[S] > 0), msf = round(msf(r[S]), 2), usd85 = round(85 * msf(r[S])), msf_cap200 = round(msf(r2[S]), 2)) }))
print(W[sites_covered > 0][order(-msf)], nrows = 30)
cat("\nLowest ceiling over soft downtown sites (m above grade, site best spot), quartiles\n"); x <- vapply(ix[S], function(i) max(cl[i]), 0); print(round(quantile(x[is.finite(x)], c(.1, .25, .5, .75, .9))))
cat("Soft downtown sites with part of the site outside every cone:", sum(!is.finite(x)), "\n")
gr <- readRDS("data/released_sites.rds"); e <- extract(rast("data/ground10m.tif"), st_coordinates(st_transform(st_as_sf(gr[is.finite(ground)], coords = c("x", "y"), crs = 26910), 26910)))[, 1]
cat("Ground check, federal model minus 1 m contours: median", round(median(e - gr[is.finite(ground), ground], na.rm = TRUE), 1), "m, 90% within", round(quantile(abs(e - gr[is.finite(ground), ground]), .9, na.rm = TRUE), 1), "m\n")
saveRDS(info, "data/held_back.rds")
