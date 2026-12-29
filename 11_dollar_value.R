# Freed height -> extra tower floor area -> dollars, for released downtown sites.
# An upper-end screen, not a forecast: it assumes the cone was what limited each tower.
suppressPackageStartupMessages(library(data.table))
SQFT <- 10.7639; STOREY <- 2.9     # m per floor, from the 800 Granville drawings
PLATE <- c(510, 604, 697)          # m2; guideline range and midpoint, council 20240710 pspc1
PER_TOWER <- 2400                  # m2 of site per tower: a 24.6 m square plus 24.4 m spacing
PODIUM <- 1.5                      # podium floor area / site area (only matters under a density cap)
PROFIT <- 0.15                     # viable margin on cost used by the City's consultant
m <- readRDS("data/height_gained.rds")[downtown == TRUE]; k <- readRDS("data/cells.rds")
cells <- data.table(id = k$id, new = k$new, k$old |> as.data.table())[id %in% m$tax_coord]

# Put the tower(s) on the part of the site with the highest ceiling, before and after.
floors <- function(slope = "mid", cap = 137.2, plate = 604, fsr = Inf) {
  best <- function(v, n) mean(sort(pmin(pmax(v, 0), cap), decreasing = TRUE)[seq_len(min(n, length(v)))])
  x <- merge(cells, m[, .(id = tax_coord, area)], by = "id")
  x <- x[, { t <- max(1, floor(area[1] / PER_TOWER)); n <- max(1, round(t * plate / 64))
    f <- function(h) min(t * plate * floor(h / STOREY) + PODIUM * area[1], fsr * area[1])
    a <- f(best(get(slope), n)); b <- f(best(new, n)); .(towers = t, old_m2 = a, gain_m2 = max(0, b - a)) }, by = id]
  merge(x, m[, .(id = tax_coord, soft, land, area, zd, lowest_old)], by = "id") }
s <- floors(); msf <- function(v) sum(v) * SQFT / 1e6
runs <- rbindlist(list(
  c("Central", "mid", 137.2, 604, Inf), c("Old ceilings lower", "low", 137.2, 604, Inf),
  c("Old ceilings higher", "high", 137.2, 604, Inf), c("Small floor plate", "mid", 137.2, 510, Inf),
  c("Large floor plate", "mid", 137.2, 697, Inf), c("Height cap 91.4 m", "mid", 91.4, 604, Inf),
  c("Density cap 10 FSR", "mid", 137.2, 604, 10)) |> lapply(\(v) { r <- floors(v[2], as.numeric(v[3]), as.numeric(v[4]), as.numeric(v[5]))
    data.table(case = v[1], sites_gaining = r[soft & gain_m2 > 0, .N], soft_msf = r[soft == TRUE, msf(gain_m2)], all_msf = msf(r$gain_m2)) }))
cat("Extra floor area (million sq ft)\n"); print(runs[, .(case, sites_gaining, soft_msf = round(soft_msf, 2), all_msf = round(all_msf, 2))])

p <- fread("data/price_assumptions.csv")
val <- function(r, c) round(p$market_share * p$saleable_share * r / (1 + PROFIT) - c)
p[, `:=`(low = val(revenue_low, cost_low), high = val(revenue_high, cost_high))]
cat("\nMost a builder could pay for one extra sq ft, before land ($)\n"); print(p[, .(use, low, high)])
q <- c("Office / no tower viable" = 0, "Strata with 20% social" = p[2, mean(c(low, high))], "City 2025 bonus rate" = 85, "Strata, no social" = p[3, mean(c(low, high))])
cat("\nValue on soft sites, $ million (columns: $ per sq ft)\n")
print(cbind(runs[, .(case)], round(sapply(q, function(v) runs$soft_msf * v))))
top <- s[soft == TRUE][order(-gain_m2)]
cat(sprintf("\nConcentration: top 5 soft sites hold %.0f%%, top 10 hold %.0f%% of %d gaining sites\n", 100 * top[1:5, sum(gain_m2)] / sum(top$gain_m2),
  100 * top[1:10, sum(gain_m2)] / sum(top$gain_m2), top[gain_m2 > 0, .N]))
cat("Implied density with the new ceiling, soft gaining sites (FSR quartiles):", top[gain_m2 > 0, round(quantile((old_m2 + gain_m2) / area, c(.25, .5, .75)), 1)], "\n")
z <- top[land / area > 1000]
cat("Check: assessed land $ per sq ft of floor area already possible under the old ceiling, quartiles:", z[, round(quantile(land / (old_m2 * SQFT), c(.25, .5, .75)))], "(n =", nrow(z), ")\n")
cat("Soft gaining sites with nominal assessed land (exempt or public):", top[gain_m2 > 0 & land / area <= 1000, .N], "holding", round(top[land / area <= 1000, msf(gain_m2)], 2), "msf\n")
b <- m$built[match(top$id, m$tax_coord)]
cat("Soft floor area by evidence (msf): built before 1990", round(top[is.finite(b), msf(gain_m2)], 2), "| no year recorded", round(top[!is.finite(b), msf(gain_m2)], 2),
    "| in heritage zones HA-*", round(top[grepl("^HA", zd), msf(gain_m2)], 2), "\n")
print(top[1:10, .(id, zd, area, towers, gain_m2 = round(gain_m2), land_m = round(land / 1e6, 1), lowest_old)])
