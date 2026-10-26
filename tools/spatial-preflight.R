#!/usr/bin/env Rscript
# Exercise the backend, not just namespace loading. Required in spatial CI.
for (package in c("sf", "geojsonsf")) {
  if (!requireNamespace(package, quietly = TRUE)) {
    stop("Spatial preflight requires ", package, call. = FALSE)
  }
}
geometry <- sf::st_sfc(
  sf::st_polygon(list(matrix(c(0, 0, 1, 0, 1, 1, 0, 1, 0, 0),
                            ncol = 2, byrow = TRUE))), crs = 4326
)
stopifnot(isTRUE(sf::st_is_valid(geometry)), !sf::st_is_empty(geometry))
encoded <- as.character(geojsonsf::sfc_geojson(geometry))
stopifnot(length(encoded) == 1L, grepl("Polygon", encoded, fixed = TRUE))
cat("Spatial preflight passed: valid WGS84 polygon serialized to GeoJSON\n")
print(sf::sf_extSoftVersion())
