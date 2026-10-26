.test_output_dir <- function() {
  # Write to project root test_output/ (CLAUDE.md: "Always save visual test HTML
  # files to test_output/ in the project root, not /tmp/")
  pkg_root <- tryCatch(
    rprojroot::find_package_root_file(),
    error = function(e) normalizePath(file.path(getwd(), "../../.."), mustWork = FALSE)
  )
  file.path(pkg_root, "test_output")
}

.phase35_square_ring <- function(xmin = 0, ymin = 0, xmax = 1, ymax = 1) {
  matrix(
    c(
      xmin, ymin,
      xmax, ymin,
      xmax, ymax,
      xmin, ymax,
      xmin, ymin
    ),
    ncol = 2,
    byrow = TRUE
  )
}

.phase38_make_facet_wrap_sf <- function() {
  sf::st_sf(
    facet = factor(
      c("polygon", "point", "line", "mixed", "mixed", "mixed", "mixed"),
      levels = c("polygon", "point", "line", "mixed", "empty")
    ),
    label = c("polygon", "point", "line", "mixed-polygon", "mixed-point", "mixed-line", "collection"),
    value = c(1, 2, 3, 4, 5, 6, 7),
    geometry = sf::st_sfc(
      sf::st_polygon(list(.phase35_square_ring(0, 0, 1, 1))),
      sf::st_point(c(-60, 10)),
      sf::st_linestring(matrix(c(0, 20, 1, 21), ncol = 2, byrow = TRUE)),
      sf::st_polygon(list(.phase35_square_ring(60, 30, 61, 31))),
      sf::st_point(c(62, 32)),
      sf::st_linestring(matrix(c(63, 33, 64, 34), ncol = 2, byrow = TRUE)),
      sf::st_geometrycollection(list(sf::st_point(c(120, 45)))),
      crs = 4326
    )
  )
}

.phase38_make_facet_grid_sf <- function() {
  sf::st_sf(
    row = factor(
      c("north", "north", "south", "south", "south", "south", "south"),
      levels = c("north", "south", "empty-row")
    ),
    col = factor(
      c("west", "east", "west", "east", "east", "east", "east"),
      levels = c("west", "east")
    ),
    label = c("polygon", "point", "line", "mixed-polygon", "mixed-point", "mixed-line", "collection"),
    value = c(1, 2, 3, 4, 5, 6, 7),
    geometry = sf::st_sfc(
      sf::st_polygon(list(.phase35_square_ring(0, 0, 1, 1))),
      sf::st_point(c(-60, 10)),
      sf::st_linestring(matrix(c(0, 20, 1, 21), ncol = 2, byrow = TRUE)),
      sf::st_polygon(list(.phase35_square_ring(60, 30, 61, 31))),
      sf::st_point(c(62, 32)),
      sf::st_linestring(matrix(c(63, 33, 64, 34), ncol = 2, byrow = TRUE)),
      sf::st_geometrycollection(list(sf::st_point(c(120, 45)))),
      crs = 4326
    )
  )
}

.phase38_make_facet_empty_sf <- function() {
  sf::st_sf(
    facet = factor(
      c("polygon", "point", "line"),
      levels = c("polygon", "point", "line", "empty-a", "empty-b")
    ),
    label = c("polygon", "point", "line"),
    value = c(1, 2, 3),
    geometry = sf::st_sfc(
      sf::st_polygon(list(.phase35_square_ring(0, 0, 1, 1))),
      sf::st_point(c(-60, 10)),
      sf::st_linestring(matrix(c(0, 20, 1, 21), ncol = 2, byrow = TRUE)),
      crs = 4326
    )
  )
}
