test_that("DOM polygon paths retain closure, facet styling, row keys, interactions and zoom datum", {
  skip_browser_visual_smoke()
  skip_if_not_installed("crosstalk")
  df <- data.frame(x = c(0,2,1.6,0.2,3,5,4.6,3.2), y = c(0,0.3,1.8,1.4,1,1.3,2.8,2.4),
                   group = rep(c("A", "B"), each = 4))
  p <- ggplot2::ggplot(df, ggplot2::aes(x, y, group = group, fill = group)) +
    ggplot2::geom_polygon(colour = "black", alpha = 0.7) +
    ggplot2::scale_fill_manual(values = c(A = NA, B = "steelblue"), na.value = NA) + ggplot2::facet_wrap(~group)
  p$data <- crosstalk::SharedData$new(df, key = paste0("row-", 1:8), group = "polygon-contract")
  w <- browser_interaction_widget(p) |> d3_zoom() |> d3_transitions(duration = 0)
  b <- browser_contract(w, "polygon-contract")
  on.exit(b$session$close(), add = TRUE)
  expect_equal(unlist(b$js("Array.from(document.querySelectorAll('.panel')).map(p=>p.querySelectorAll('path.geom-polygon').length)")), c(1,1))
  expect_true(b$js("Array.from(document.querySelectorAll('path.geom-polygon')).every(n=>/Z$/i.test(n.getAttribute('d')) && !/NaN|Infinity/.test(n.getAttribute('d')) && n.closest('[clip-path]'))"))
  expect_equal(unlist(b$js("Array.from(document.querySelectorAll('path.geom-polygon')).map(n=>n.getAttribute('data-crosstalk-key'))")), c("row-1","row-5"))
  expect_equal(b$js("document.querySelector('path.geom-polygon').getAttribute('fill')"), "none")
  result <- browser_exercise_mark(b, "path.geom-polygon")
  expect_public_browser_rows(result)
  expect_equal(result$click$x, df$x[1])
  b$js("var before=document.querySelector('path.geom-polygon').getAttribute('d'),p=document.querySelector('.panel');d3.select(p).call(p.__gg2d3_zoom.behavior.transform,d3.zoomIdentity.scale(2));")
  b$js("new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve)))")
  expect_true(b$js("before!==document.querySelector('path.geom-polygon').getAttribute('d')"))
  finish_browser_contract(b, list(paths = 2, selected = length(result$brush)))
})
