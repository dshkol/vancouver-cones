# Follow-ups to 03: a 2024-only lower bound, and downtown comparison sites.
suppressPackageStartupMessages({library(sf); library(data.table)})
d <- readRDS("data/reform.rds")[multi & area >= 1500]
d[, released := grepl("^released", status)]

# The guidelines list later (2025/26) amendments to J2 (Creekside) and 9.1/9.2
# (Cambie St). Released sites those old cones never touched owe nothing to them.
rd <- function(f) st_make_valid(st_transform(st_read(f, quiet = TRUE), 26910))
pre <- rd("data/history/view-cones_20240203.geojson")
late <- st_union(pre[grepl("^(9\\.|J1)", pre$name), ])
p <- rd("data/parcels.geojson"); p <- p[p$tax_coord %in% d[released == TRUE, tax_coord], ]
tl <- unique(p$tax_coord[lengths(st_intersects(p, late)) > 0])
cat("Released sites:", d[, sum(released)],
    "| attributable to 2024 alone:", d[released & !tax_coord %in% tl, .N],
    "| of those, soft:", d[released & soft & !tax_coord %in% tl, .N], "\n\n")

d[, downtown := zd %in% c("DD", "FCCDD", "BCPED", "CWD", "HA-1", "HA-1A", "HA-2", "HA-3")]
print(dcast(d, status ~ downtown, value.var = "soft",
            fun.aggregate = list(length, sum)))

cat("\nDowntown MDE, released vs still covered (independent sites)\n")
x <- d[downtown & land > 0 & prev > 0]; x[, g := log(land / prev)]
for (k in c(FALSE, TRUE)) { y <- x[!k | soft]
  n1 <- y[released == TRUE, .N]; z <- y[status == "still covered", g]
  z <- pmin(pmax(z, quantile(z, .02)), quantile(z, .98))
  cat(sprintf("%s: released %d, still covered %d, sd %.3f, MDE %.1f%%\n",
      if (k) "soft" else "all", n1, length(z), sd(z), 280 * sd(z) * sqrt(1/n1 + 1/length(z)))) }
