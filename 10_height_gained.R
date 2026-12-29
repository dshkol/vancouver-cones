# Height freed at each released site: old lowest ceiling versus new lowest ceiling, on an
# 8 m grid across the site, with both capped at the height policy would allow anyway.
suppressPackageStartupMessages({library(sf); library(data.table)})
CAPS <- c(91.4, 137.2)   # downtown base and discretionary maximum (m above grade)
rd <- function(f) st_make_valid(st_transform(st_read(f, quiet = TRUE), 26910))
s <- readRDS("data/released_sites.rds"); setnames(s, "old", "old_groups")
p <- rd("data/parcels.geojson"); p <- p[which(p$tax_coord %in% s$tax_coord), ]
p$id <- p$tax_coord
g <- do.call(rbind, lapply(seq_len(nrow(p)), function(i) {
  x <- st_make_grid(p[i, ], 8, what = "centers"); x <- x[lengths(st_intersects(x, p[i, ])) > 0]
  if (!length(x)) x <- st_point_on_surface(st_geometry(p[i, ])); st_sf(id = p$id[i], geometry = x) }))
old <- fread("data/old_ceilings.csv", colClasses = list(character = "cone"))
qe <- fread("data/qe_ceilings.csv", colClasses = list(character = "cone"))
O <- st_transform(st_as_sf(old, coords = c("lon", "lat"), crs = 4326), 26910)
Q <- st_transform(st_sfc(st_point(c(-123.11243625, 49.24215615)), crs = 4326), 26910)
pre <- rd("data/history/view-cones_20240203.geojson"); pre$id <- trimws(sub("-.*", "", pre$name))
post <- rd("data/view-cones.geojson"); post$id <- post$view_number
known <- c(old$cone, qe$cone)
hit <- st_intersects(g, pre); miss <- setdiff(unique(pre$id[unlist(hit)]), known)
cat("Old cones over released sites with no ceiling estimate:", if (length(miss)) miss else "none", "\n")
post <- post[grepl("^3\\.", post$id), ]          # released sites: only QE cones can remain
dQ <- as.numeric(st_distance(g, Q)); xy <- st_coordinates(g); oxy <- st_coordinates(O)
low <- function(cones, shift, skip = "none", who = FALSE) {                  # lowest ceiling (geodetic) over each point
  out <- rep(Inf, nrow(g)); w <- rep(NA_character_, nrow(g)); h <- st_intersects(cones, g)
  for (k in seq_len(nrow(cones))) { i <- h[[k]]; c <- cones$id[k]; if (!length(i) || !c %in% known || grepl(skip, c)) next
    v <- if (c %in% qe$cone) qe$z0[1] + qe$slope[qe$cone == c] * dQ[i] else { j <- match(c, old$cone)
      old$z0[j] + (old$slope_pct[j] + shift * (old$slope_from[j] == "photo")) / 100 *
        sqrt((xy[i, 1] - oxy[j, 1])^2 + (xy[i, 2] - oxy[j, 2])^2) }
    w[i] <- fifelse(v < out[i], c, w[i]); out[i] <- pmin(out[i], v) }; if (who) w else out }
was <- qe[cone == "3.2.4", slope]; qe[cone == "3.2.4", slope := fread("data/current_ceilings.csv")[cone == "3.2.4", slope_pct / 100]]
new <- low(post, 0); qe[cone == "3.2.4", slope := was]   # 3.2.4 was raised in 2025
G <- s$ground[match(g$id, s$tax_coord)]
res <- function(shift, cap, skip = "none") data.table(id = g$id, o = pmax(pmin(low(pre, shift, skip) - G, cap), 0), n = pmin(new - G, cap))[
  is.finite(o), .(old = mean(o), new = mean(n), gain = mean(n - o)), by = id]
m <- merge(s, res(0, 137.2), by.x = "tax_coord", by.y = "id");
r91 <- res(0, 91.4); m[, gain91 := r91$gain[match(tax_coord, r91$id)]]
cat("Sites modelled:", nrow(m), "of", nrow(s), "\n\nMetres freed (site average), by cap and slope error\n")
for (cap in CAPS) for (sh in c(-.25, 0, .3)) { r <- res(sh, cap); r <- merge(r, m[, .(id = tax_coord, soft, area, downtown)], by = "id")
  cat(sprintf("cap %5.1f shift %+.2f: median %4.1f  mean %4.1f | >3 m: %d (soft %d) | >10 m: %d (soft %d) | downtown >10 m: %d (soft %d)\n", cap, sh, median(r$gain), mean(r$gain),
    sum(r$gain > 3), sum(r$gain > 3 & r$soft), sum(r$gain > 10), sum(r$gain > 10 & r$soft), sum(r$gain > 10 & r$downtown), sum(r$gain > 10 & r$downtown & r$soft))) }
cat("\nCentral case by area (cap 137.2)\n"); print(m[, .(sites = .N, soft = sum(soft), old = round(median(old)), new = round(median(new)),
  gain = round(median(gain)), p90 = round(quantile(gain, .9))), by = .(downtown, status)])
w <- data.table(id = g$id, w = low(pre, 0, who = TRUE))[!is.na(w), .N, by = .(id, w)][order(-N)][!duplicated(id)]
m[, lowest_old := w$w[match(tax_coord, w$id)]]
cat("\nOld cone that set the limit on most of the site\n")
print(m[, .(sites = .N, soft = sum(soft), downtown = sum(downtown), gain = round(median(gain))), by = lowest_old][order(-sites)])
x <- merge(res(0, 137.2, "^J1"), m[, .(id = tax_coord, soft, downtown)], by = "id")
cat("\nIgnoring the Creekside (J) cones, >10 m freed:", x[gain > 10, .N], "| downtown", x[gain > 10 & downtown, .N], "(soft", x[gain > 10 & downtown & soft, .N], ")\n")
late <- function(rx) { u <- st_union(pre[grepl(rx, pre$id), ]); unique(p$id[lengths(st_intersects(p, u)) > 0]) }
a <- late("^(9\\.|J1)"); b <- late("^(9\\.|J1|12\\.2)")
cat("\nTied to July 2024 alone:", s[!tax_coord %in% a, .N], "| also treating 12.2 as a later removal:", s[!tax_coord %in% b, .N],
    "(soft", s[!tax_coord %in% b, sum(soft)], ") | of those, >10 m freed:", m[!tax_coord %in% b & gain > 10, .N], "\n")
saveRDS(m, "data/height_gained.rds")
saveRDS(list(id = g$id, new = new - G, old = lapply(c(low = -.25, mid = 0, high = .3), function(h) low(pre, h) - G)), "data/cells.rds")   # 8 m grid, m above grade
