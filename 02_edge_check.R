# Exploratory: jump in log assessed land value per m2 at the outer edge of the
# union of cones. Local linear, triangular weights, conventional (not spatially
# robust) standard errors. Not a causal estimate; see README.
library(data.table)
d <- readRDS("data/d.rds")[area > 100 & land > 0]

zones <- c("ALL", "Commercial", "Comprehensive Development", "Residential",
           "Residential Inclusive", "Industrial")
for (z in zones) for (bw in c(75, 150)) {
  h <- d[abs(dist) <= bw & (z == "ALL" | zc == z)]
  h[, w := 1 - abs(dist) / (bw + 1)]
  f <- if (z == "ALL") log(psm) ~ inn * dist + factor(zc) else log(psm) ~ inn * dist
  m <- summary(lm(f, h, weights = w))$coefficients["innTRUE", ]
  cat(sprintf("%-26s bw%-3d n=%-5d jump=%+.3f se=%.3f\n", z, bw, nrow(h), m[1], m[2]))
}
