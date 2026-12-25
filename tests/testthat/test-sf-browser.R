test_that("DOM spatial families retain projected panel anchors and public source-row interactions", {
  skip_browser_visual_smoke()
  skip_if_not_installed("sf")
  skip_if_not_installed("geojsonsf")
  ring <- matrix(c(0,0,1,0,1,1,0,1,0,0), ncol = 2, byrow = TRUE)
  line <- matrix(c(3,0,4,1), ncol = 2, byrow = TRUE)
  source <- sf::st_sf(label = paste0("row-", 1:6),
    panel = factor(c("A","A","A","A","B","B"), levels = c("A","B","empty")),
    geometry = sf::st_sfc(sf::st_polygon(list(ring)), sf::st_multipolygon(list(list(ring + 2))),
      sf::st_point(c(2,2)), sf::st_multipoint(matrix(c(2,3,3,3), ncol=2, byrow=TRUE)),
      sf::st_linestring(line), sf::st_multilinestring(list(line, line + 2)), crs = 4326))
  for (crs in c(4326, 3857)) {
    plot <- ggplot2::ggplot(sf::st_transform(source, crs), ggplot2::aes(fill = label, colour = label)) +
      ggplot2::geom_sf() + ggplot2::facet_wrap(~panel, drop = FALSE)
    b <- browser_contract(browser_interaction_widget(plot), paste0("spatial-contract-", crs))
    tryCatch({
      js <- b$js
      counts <- unlist(js("Array.from(document.querySelectorAll('.panel')).map(p=>p.querySelectorAll('.geom-sf').length)"))
      expect_equal(counts, c(5,2,0))
      expect_true(js("Array.from(document.querySelectorAll('.geom-sf')).every(n=>n.closest('[clip-path]') && Number.isFinite(+n.getAttribute('data-cx')) && Number.isFinite(+n.getAttribute('data-cy')) && !/NaN|Infinity/.test(n.getAttribute('d')||''))"))
      result <- browser_exercise_mark(b, "circle.geom-sf-point")
      expect_public_browser_rows(result)
      ids <- vapply(result$brush, `[[`, numeric(1), "row_id")
      expect_setequal(ids, 1:4)
      expect_false(anyDuplicated(ids) > 0)
      expect_equal(result$click$label, "row-3")
      expect_false(grepl("_geom|_centroid|_pointIndex", result$tooltip))
      finish_browser_contract(b, list(counts = counts, selected = ids))
    }, finally = b$session$close())
  }
})

test_that("a mixed sf panel exposes its point and label without leaking other facets", {
  skip_browser_visual_smoke()
  skip_if_not_installed("sf")
  skip_if_not_installed("geojsonsf")

  panel <- function(x) factor(x, levels = c("A", "B", "empty"))
  # A skipped first row leaves different point and annotation row_id values per panel.
  points <- sf::st_sf(
    panel = panel(c("A", "A", "B")), label = c("skipped", "point-A", "point-B"),
    geometry = sf::st_sfc(
      sf::st_geometrycollection(list(sf::st_point(c(25, 25)))),
      sf::st_point(c(0, 0)), sf::st_point(c(10, 10)), crs = 4326
    )
  )
  labels <- sf::st_sf(
    panel = panel(c("A", "B")), label = c("label-A", "label-B"),
    geometry = sf::st_sfc(sf::st_point(c(3, 1)), sf::st_point(c(14, 11)), crs = 4326)
  )
  plot <- ggplot2::ggplot() +
    ggplot2::geom_sf(ggplot2::aes(colour = label), data = points) +
    ggplot2::geom_sf_label(ggplot2::aes(label = label), data = labels, fun.geometry = identity) +
    ggplot2::facet_wrap(~panel, drop = FALSE)

  expect_warning(widget <- browser_interaction_widget(plot), "geom_sf layer skipped 1 unsupported")
  b <- browser_contract(widget, "spatial-mixed-panels")
  on.exit(b$session$close(), add = TRUE)
  counts <- b$js("Array.from(document.querySelectorAll('.panel'), p => [
    p.querySelectorAll('circle.geom-sf-point').length,
    p.querySelectorAll('g.geom-sf-label').length
  ])")
  expect_equal(counts, list(list(1, 1), list(1, 1), list(0, 0)))
  expect_true(b$js("Array.from(document.querySelectorAll('.geom-sf')).every(n =>
    ['data-cx', 'data-cy'].every(k => Number.isFinite(parseFloat(n.getAttribute(k)))))"))

  exercise <- function(selector, expected, facet) {
    result <- browser_exercise_mark(b, selector)
    expect_public_browser_rows(result)
    expect_equal(result$click$label, expected)
    expect_equal(result$hover$label, expected)
    expect_equal(result$shiny$value$label, expected)
    expect_match(result$tooltip, expected, fixed = TRUE)
    expect_false(grepl("_sfAnchor|_geom|_crosstalk|_layerVarNames", result$tooltip))
    selected <- vapply(result$brush, `[[`, character(1), "label")
    expect_equal(sort(selected), paste0(c("label-", "point-"), facet))
    selected
  }
  selected <- list(
    A = exercise(".panel-1 circle.geom-sf-point", "point-A", "A"),
    B = exercise(".panel-2 g.geom-sf-label", "label-B", "B")
  )
  finish_browser_contract(b, list(counts = counts, selected = selected))
})
