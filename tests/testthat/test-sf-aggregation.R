skip_if_not_installed("sf")
skip_if_not_installed("geojsonsf")

test_that("mixed sf layers preserve accepted geometry order and panel bounds", {
  panel <- function(x) factor(x, levels = c("A", "B", "empty"))
  square <- function(offset) {
    ring <- matrix(c(0, 0, 1, 0, 1, 1, 0, 1, 0, 0), ncol = 2, byrow = TRUE)
    sf::st_polygon(list(ring + offset))
  }
  base <- sf::st_sf(
    facet = panel(c("A", "A", "B")),
    geometry = sf::st_sfc(
      square(0),
      sf::st_geometrycollection(list(sf::st_point(c(25, 25)))),
      square(10),
      crs = 4326
    )
  )
  anchor <- function(facet, xy) {
    sf::st_sf(facet = panel(facet), label = facet,
              geometry = sf::st_sfc(sf::st_point(xy), crs = 4326))
  }
  a <- anchor("A", c(3, 4))
  b <- anchor("B", c(14, 15))

  plot <- ggplot2::ggplot() +
    ggplot2::geom_sf(data = base) +
    ggplot2::geom_sf_text(ggplot2::aes(label = label), data = a, fun.geometry = identity) +
    ggplot2::geom_sf_label(ggplot2::aes(label = label), data = b, fun.geometry = identity) +
    ggplot2::facet_wrap(~facet, drop = FALSE)

  expect_warning(ir <- as_d3_ir(plot), "geom_sf layer skipped 1 unsupported")
  expect_equal(vapply(ir$layers, `[[`, character(1), "geom"), c("sf", "sf_text", "sf_label"))
  expect_equal(ir$layers[[1]]$sf_diagnostics$accepted_rows, c(1L, 3L))
  expect_equal(ir$layers[[1]]$sf_diagnostics$skipped_rows, 2L)
  expect_equal(vapply(ir$layers[[1]]$data, `[[`, numeric(1), "row_id"), c(1, 3))

  expected <- list(base[c(1, 3), ], a, b)
  for (i in seq_along(expected)) {
    layer <- ir$layers[[i]]
    rows <- expected[[i]]
    expect_equal(vapply(layer$data, `[[`, integer(1), "PANEL"), as.integer(rows$facet))
    expect_length(layer$geometries, length(layer$data))
    expect_equal(layer$geometries, as.character(geojsonsf::sfc_geojson(sf::st_geometry(rows))))
  }

  expect_equal(ir$coord$bbox, c(0, 0, 14, 15))
  expect_length(ir$panels, 3L)
  expect_equal(ir$panels[[1]]$sf_bbox, c(0, 0, 3, 4))
  expect_equal(ir$panels[[2]]$sf_bbox, c(10, 10, 14, 15))
  expect_null(ir$panels[[3]]$sf_bbox)
})
