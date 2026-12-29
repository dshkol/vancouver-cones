# Ceilings of the cones in force now, read off the photos on the City's public view pages
# (2024-26) with the same skyline method as 08.
# Input, not committed: data/photos_current/*.png (see 00_download.sh).
source("skyline.R"); suppressPackageStartupMessages({library(sf); library(terra)})
QE <- c(-123.11243625, 49.24215615); Z_QE <- 124.6
g <- st_read("data/view-cones.geojson", quiet = TRUE)
v <- lapply(setNames(seq_len(nrow(g)), g$view_number), function(i) {
  p <- unique(st_coordinates(g[i, ])[, 1:2]); id <- g$view_number[i]
  k <- if (id == "K") which.max(p[, 2]) else which.min(p[, 2])      # K looks south
  o <- if (grepl("^3", id)) QE else p[k, ]; list(o = o, a = range(apply(p[-k, ], 1, function(q) az(o, q)))) })
# Eye heights: City figures where published, else 1 m elevation model + 1.5 m (deck for the bridge)
u <- "/vsicurl/https://canelevation-dem.s3.ca-central-1.amazonaws.com/hrdem-mosaic-1m/2_3-mosaic-1m-"
R <- list(dsm = rast(paste0(u, "dsm.tif")), dtm = rast(paste0(u, "dtm.tif")))
read_h <- function(r, ll, w, f) { p <- crds(project(vect(rbind(ll), crs = "EPSG:4326"), crs(r)))
  a <- crop(r, ext(p[1]-w, p[1]+w, p[2]-w, p[2]+w)); q <- crds(a, na.rm = FALSE); f(values(a)[sqrt((q[,1]-p[1])^2 + (q[,2]-p[2])^2) <= w, 1]) }
med <- function(x) median(x, na.rm = TRUE)
z <- rbindlist(lapply(names(v), function(i) data.table(cone = i, lon = v[[i]]$o[1], lat = v[[i]]$o[2],
  z0 = read_h(if (i == "E") R$dsm else R$dtm, v[[i]]$o, 4, med) + 1.5, z_from = if (i == "E") "bridge deck + 1.5" else "ground + 1.5")))
z[cone %in% c("G1", "G2"), `:=`(z0 = 5, z_from = "City document")]; z[cone == "H", `:=`(z0 = 6.5, z_from = "City document")]
z[grepl("^3", cone), `:=`(z0 = Z_QE, z_from = "City document")]

L <- fread("data/current_photo_lines.csv", colClasses = list(character = "cone"))
WN <- fread("data/current_photo_windows.csv")  # search windows, set by eye to avoid clouds, wires and trees
F0 <- 4400; SHIFT <- 70                                      # resample every photo to this focal length (px)
one <- function(im, det) { l <- L[image == im][order(x_west)]; a <- l$cone[1]; b <- l$cone[nrow(l)]
  x <- png::readPNG(sprintf("data/photos_current/%s.png", im))[, , 1:3]
  aw <- v[[a]]$a[1]; ae <- v[[b]]$a[2]; x1 <- l$x_west[1]; x2 <- l$x_east[nrow(l)]; W <- ncol(x)
  f <- uniroot(function(f) (atan((x2 - W/2)/f) - atan((x1 - W/2)/f)) * 180/pi - (ae - aw), c(100, 90000))$root
  k <- F0 / f; ri <- function(n) pmin(pmax(round((seq_len(floor(n * k)) - .5) / k + .5), 1), n)
  x <- x[ri(nrow(x)), ri(W), ]
  w <- WN[image == im]; w <- if (nrow(w)) unlist(w[, .(first_row, x_from, x_to)]) * k else NULL
  fit_photo(x, v[[a]]$o, z[cone == a, z0], aw, ae, x1 * k, x2 * k, setNames(l$row * k, l$cone), w, det, shift = SHIFT)[, `:=`(image = im, scale = round(k, 2), detector = det)] }
K <- CJ(im = unique(L$image), det = c("blue", "relative"))
Q <- parallel::mcmapply(function(i, d) tryCatch(one(i, d), error = function(e) data.table(image = i, cone = paste("failed:", conditionMessage(e)))), K$im, K$det, SIMPLIFY = FALSE, mc.cores = 5)
if (Sys.getenv("OVERLAY") != "") { png(Sys.getenv("OVERLAY"), 1800, 1900); par(mfrow = c(6, 4), mar = c(0, 0, 1.2, 0))
  for (i in which(!duplicated(K$im))) { i <- i + (Q[[i]]$ratio[1] < Q[[i + 1]]$ratio[1] | K$im[i] == 'view-cone-h'); d <- attr(Q[[i]], "d"); if (is.null(d)) next
    x <- png::readPNG(sprintf("data/photos_current/%s.png", K$im[i])); k <- Q[[i]]$scale[1]; H <- nrow(x); W <- ncol(x)
    X <- d$cols / k; lo <- max(1, min(d$top, na.rm = TRUE)/k - 100/k); hi <- min(H, max(d$L)/k + 90/k)
    plot(NA, xlim = range(X), ylim = c(hi, lo), axes = FALSE, xaxs = "i", yaxs = "i"); rasterImage(x[round(lo):round(hi), round(min(X)):round(max(X)), 1:3], min(X), hi, max(X), lo)
    lines((d$cols - d$best["sx"]) / k, (d$best["h"] - d$off + d$best["tl"] * (d$cols - d$W/2)) / k, col = "red", lwd = 2); title(paste(K$im[i], K$det[i], round(Q[[i]]$ratio[1], 1))) }
  invisible(dev.off()) }
A <- rbindlist(Q, fill = TRUE)[ratio == 0, ratio := Inf][, ok := abs(sx) < SHIFT][order(image, cone, -ok, -ratio)]
A[, alt := slope[2], by = .(image, cone)]; A <- unique(A, by = c("image", "cone"))
old <- fread("data/photo_slopes.csv", colClasses = list(character = "cone"))[, .(cone, old_photo = slope_pct)]
same <- c(A = "A", B1 = "B1", B2 = "B2", D = "D", E = "E2.1", G1 = "G1.2", G2 = "G1.2", "10" = "10", "3.2.1" = "3.2.1", "3.2.2" = "3.2.2", "3.2.3" = "3.2.3")
A[, unchanged_old := old$old_photo[match(same[cone], old$cone)]]
print(A[, .(image, cone, scale, detector, score, ratio, sx, slope, alt, unchanged_old)], nrows = 40)
saveRDS(list(A = A, z = z, v = v), "data/current_fit.rds")
# View K: anchored on City Hall's roof instead of mountains
kz <- z[cone == "K", z0]; ch <- c(-123.114, 49.26088)
top <- read_h(R$dsm, ch, 12, function(x) quantile(x, .97, na.rm = TRUE)); dk <- as.numeric(st_distance(st_sfc(st_point(v$K$o), crs = 4326), st_sfc(st_point(ch), crs = 4326)))
fk <- (737 - 579) / (tan((diff(v$K$a)) * pi/180))
cat(sprintf("K: City Hall roof %.1f m at %.0f m, focal %.0f px, slope %.2f%%\n", top, dk, fk, 100 * ((top - kz) / dk - (402 - 322) / fk)))
print(z[, .(cone, z0 = round(z0, 1), z_from)])

# Final table. QE cones keep the site-calibrated slopes from 05; the City's 2025 change put
# 3.2.4 level with 3.2.3. G1 and G2 share the published G1.2 line. 9.1 takes its offset from 9.2.
a <- function(i, c) A[image == i & cone == c, slope]; qe <- fread("data/qe_ceilings.csv")
s <- A[!grepl("^3", cone) & !image %in% "cambie-street-view-9", .(cone, slope_pct = slope, slope_from = "photo")]
s <- rbind(s, data.table(cone = "9.1", slope_pct = a("cambie-street-view-photo-9.2", "9.2") + a("cambie-street-view-9", "9.1") - a("cambie-street-view-9", "9.2"), slope_from = "photo"),
  data.table(cone = "K", slope_pct = 100 * ((top - kz) / dk - (402 - 322) / fk), slope_from = "City Hall roof"),
  qe[cone %in% c("3.2.1", "3.2.2", "3.2.3"), .(cone, slope_pct = 100 * slope, slope_from = "calibrated sites")],
  data.table(cone = "3.2.4", slope_pct = 100 * qe[cone == "3.2.3", slope], slope_from = "level with 3.2.3"))
s[cone %in% c("G1", "G2"), `:=`(slope_pct = 100 * (55.94 - 5) / 946.17, slope_from = "2010 report")]
# H: the City lists no change since 2010, but its photos since 2023 draw the line about 1.8 points
# higher than its 2016 photo and its published figures. The published figures are used here;
# 14 tests the photo value.
s[cone == "H", `:=`(slope_pct = 100 * (40.64 - 6.5) / 982.77, slope_from = "2010 report")]
out <- merge(z, s, by = "cone"); stopifnot(nrow(out) == nrow(g))
fwrite(out[, .(cone, lon = round(lon, 6), lat = round(lat, 6), z0 = round(z0, 2), slope_pct = round(slope_pct, 3), z_from, slope_from)], "data/current_ceilings.csv")
print(out[, .(cone, z0 = round(z0, 1), slope = round(slope_pct, 2), slope_from)], nrows = 30)
