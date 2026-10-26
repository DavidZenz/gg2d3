test_that("DOM spatial annotations render literal labels, boxes and sanitized callbacks", {
  skip_browser_visual_smoke()
  skip_if_not_installed("sf")
  skip_if_not_installed("geojsonsf")
  source <- sf::st_sf(label = c("<literal>", "second"), panel = c("A", "B"),
    geometry = sf::st_sfc(sf::st_point(c(1,2)), sf::st_point(c(10,20)), crs = 4326))
  plot <- ggplot2::ggplot(source, ggplot2::aes(label = label)) + ggplot2::geom_sf_text() +
    ggplot2::geom_sf_label(fill = "white", alpha = 0.8) + ggplot2::facet_wrap(~panel)
  b <- browser_contract(browser_interaction_widget(plot), "annotation-contract")
  on.exit(b$session$close(), add = TRUE)
  expect_equal(unlist(b$js("Array.from(document.querySelectorAll('.panel')).map(p=>p.querySelectorAll('.geom-sf').length)")), c(2,2))
  expect_true(b$js("Array.from(document.querySelectorAll('g.geom-sf-label')).every(n=>n.querySelector('rect').getBBox().width>0 && n.querySelector('text'))"))
  expect_equal(b$js("document.querySelector('text.geom-sf-text').textContent"), "<literal>")
  result <- browser_exercise_mark(b, "g.geom-sf-label")
  expect_public_browser_rows(result)
  expect_equal(result$click$label, "<literal>")
  expect_false(grepl("_sfAnchor|_geom", result$tooltip))
  finish_browser_contract(b, list(labels = c("<literal>", "second")))
})
