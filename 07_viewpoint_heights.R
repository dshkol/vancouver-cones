# Eye height (geodetic m) at each pre-reform viewpoint. Surveyed values from City
# documents where they exist; otherwise Natural Resources Canada's 1 m HRDEM mosaic plus
# 1.5 m. Bridge views use the SURFACE model (the deck); the rest use bare ground.
suppressPackageStartupMessages({library(sf); library(terra); library(data.table)})
g <- st_read("data/history/view-cones_20240203.geojson", quiet = TRUE)
g$id <- trimws(sub("-.*", "", g$name))
o <- rbindlist(lapply(g$id[!grepl("^3", g$id)], function(i) {      # apex = southernmost vertex
  p <- st_coordinates(g[g$id == i, ])[, 1:2]; p <- p[which.min(p[, 2]), ]
  data.table(cone = i, lon = p[1], lat = p[2]) }))
u <- "/vsicurl/https://canelevation-dem.s3.ca-central-1.amazonaws.com/hrdem-mosaic-1m/2_3-mosaic-1m-"
dsm <- rast(paste0(u, "dsm.tif")); dtm <- rast(paste0(u, "dtm.tif"))
xy <- crds(project(vect(as.matrix(o[, .(lon, lat)]), crs = "EPSG:4326"), crs(dsm)))
med <- function(r, i) { a <- crop(r, ext(xy[i,1]-5, xy[i,1]+5, xy[i,2]-5, xy[i,2]+5))
  p <- crds(a, na.rm = FALSE); d <- sqrt((p[,1]-xy[i,1])^2 + (p[,2]-xy[i,2])^2)
  median(values(a)[d <= 4, 1], na.rm = TRUE) }
o[, `:=`(ground = sapply(.I, med, r = dtm), surface = sapply(.I, med, r = dsm))]
official <- c("22" = 32.37, "F1.1" = 28.85, "F1.2" = 28.85, "F1.3" = 28.85,
              "G1.1" = 5, "G1.2" = 5, "H1" = 6.5, "J1.1" = 7, "J1.2" = 7)
bridge <- grepl("^(12|E)", o$cone)
o[, z0 := fifelse(bridge, surface, ground) + 1.5]
o[, basis := fifelse(bridge, "bridge deck + 1.5", "ground + 1.5")]
o[cone %in% names(official), `:=`(basis = "City document", model = z0, z0 = official[cone])]
print(o[order(cone), .(cone, ground = round(ground, 1), surface = round(surface, 1), z0 = round(z0, 1), basis,
                       city_minus_model = round(z0 - model, 1))], nrows = 50)
o[, model := NULL]; fwrite(o[order(cone)][, lapply(.SD, function(x) if (is.numeric(x)) round(x, 6) else x)], "data/viewpoint_heights.csv")
