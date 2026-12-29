# What height is left at released sites that are still under Queen Elizabeth Park
# (QE) cones, and which repealed or reshaped cones used to cover them?
suppressPackageStartupMessages({library(sf); library(data.table)})
d <- readRDS("data/reform.rds")[multi & area >= 1500 & grepl("^released", status)]
rd <- function(f) st_make_valid(st_transform(st_read(f, quiet = TRUE), 26910))
p <- rd("data/parcels.geojson"); p <- p[p$tax_coord %in% d$tax_coord, ]
p <- p[order(-as.numeric(st_area(p))), ]; p <- p[!duplicated(p$tax_coord), ]
pt <- st_point_on_surface(st_geometry(p))

con <- rd("data/contours1m.geojson")
con <- con[lengths(st_intersects(con, st_as_sfc(st_bbox(st_buffer(pt, 300))))) > 0, ]
near <- st_is_within_distance(pt, con, 150)
ground <- vapply(seq_along(pt), function(i) {
  j <- near[[i]]; if (!length(j)) return(NA_real_)
  a <- as.numeric(st_distance(pt[i], con[j, ])); o <- head(order(a), 4)
  w <- 1 / pmax(a[o], .5)^2; sum(w * con$elevation[j][o]) / sum(w) }, 0)

qe <- fread("data/qe_ceilings.csv", colClasses = list(character = "cone"))
qe[cone == "3.2.4", slope := fread("data/current_ceilings.csv")[cone == "3.2.4", slope_pct / 100]]   # raised in 2025
post <- rd("data/view-cones.geojson"); post <- post[grepl("^3\\.", post$view_number), ]
o <- st_transform(st_sfc(st_point(c(-123.11243625254127, 49.242156152884434)), crs = 4326), 26910)
dist <- as.numeric(st_distance(pt, o))
hit <- st_intersects(pt, post)
cone <- vapply(hit, function(h) if (length(h)) {
  s <- qe[match(post$view_number[h], cone)]; s$cone[which.min(s$slope)] } else NA_character_, "")
height <- qe$z0[1] + qe$slope[match(cone, qe$cone)] * dist - ground

pre <- rd("data/history/view-cones_20240203.geojson")
pre$id <- sub(" *-.*", "", pre$name); pre <- pre[!grepl("^3\\.", pre$id), ]
ph <- st_intersects(p, pre)
grp <- function(id) fcase(grepl("^12", id), "Granville Bridge (12)", grepl("^9", id), "Cambie St (9)",
  grepl("^20", id), "Granville St (20)", grepl("^2[12]", id), "Main/Commercial (21-22)",
  default = "False Creek (A-J)")
r <- data.table(tax_coord = p$tax_coord, ground, cone, qe_height = height,
                old = sapply(ph, function(h) paste(sort(unique(grp(pre$id[h]))), collapse = " + ")))
d <- merge(d, r, by = "tax_coord"); saveRDS(d, "data/released_sites.rds")

x <- d[grepl("QE", status) & !is.na(qe_height)]
cat("Released sites still under QE, with a modelled ceiling:", nrow(x), "of", d[grepl("QE", status), .N], "\n")
print(x[, .(sites = .N, soft = sum(soft), p10 = round(quantile(qe_height, .1)),
            median = round(median(qe_height)), p90 = round(quantile(qe_height, .9))), keyby = cone])
cat("\nHeight left under QE (91.4 m = base DODP limit, 137.2 m = discretionary maximum)\n")
print(x[, .(sites = .N, soft = sum(soft)), keyby = .(left = cut(qe_height, c(-Inf, 60, 91.4, 115, 137.2, Inf)))])
cat("\nOld non-QE cones over those sites\n"); print(x[, .(sites = .N, soft = sum(soft)), by = old][order(-sites)])
g <- function(v) x[, .(sites = .N, soft = sum(soft)), by = v]
cat("\nCovered ONLY by Granville Bridge cones before:", x[old == "Granville Bridge (12)", .N],
    " (soft", x[old == "Granville Bridge (12)", sum(soft)], ")\n")
cat("Had a False Creek shoreline cone removed:", x[grepl("False Creek", old), .N],
    " (soft", x[grepl("False Creek", old), sum(soft)], ")\n")
cat("\nNo cone left, old cones\n"); print(d[!grepl("QE", status), .(sites = .N, soft = sum(soft)), by = old][order(-sites)])
