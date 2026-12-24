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

test_that("sf collection keeps layer batches and appends by panel key, not position", {
  points <- sf::st_sfc(sf::st_point(c(1, 2)), sf::st_point(c(3, 4)),
                       sf::st_point(c(5, 6)), sf::st_point(c(7, 8)), crs = 4326)
  first <- list(coord_geometry = points[1:2],
                panel_geometries = list("7" = points[1], "2" = points[2]))
  second <- list(coord_geometry = points[3:4],
                 panel_geometries = list("2" = points[3], "7" = points[4]))
  prior <- gg2d3_collect_sf_geometry(list(), list(), first)
  result <- gg2d3_collect_sf_geometry(prior$coord, prior$panels, second)

  expect_identical(prior$panels, first$panel_geometries)
  expect_identical(prior$coord, list(points[1:2]))
  expect_identical(result$coord, list(points[1:2], points[3:4]))
  expect_identical(names(result$panels), c("7", "2"))
  for (panel in result$panels) {
    expect_s3_class(panel, "sfc")
    expect_equal(sf::st_crs(panel), sf::st_crs(points))
  }
  expect_equal(sf::st_as_text(result$panels[["7"]]), sf::st_as_text(points[c(1, 4)]))
  expect_equal(sf::st_as_text(result$panels[["2"]]), sf::st_as_text(points[2:3]))

  empty <- list(coord_geometry = points[0], panel_geometries = list())
  expect_identical(gg2d3_collect_sf_geometry(result$coord, result$panels, empty), result)
})
