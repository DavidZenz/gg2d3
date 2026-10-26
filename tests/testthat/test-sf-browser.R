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
