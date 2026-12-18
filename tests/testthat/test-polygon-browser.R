test_that("a polygon hole has no connecting stroke before or after zoom", {
  skip_browser_visual_smoke()
  # Zoom needs a panel rectangle; theme_void() omits it in the visual reference.
  plot <- phase61_polygon_donut_plot() +
    ggplot2::theme(panel.background = ggplot2::element_rect(fill = "white", colour = NA))
  w <- gg2d3(plot, width = 1000, height = 625) |>
    d3_zoom() |> d3_transitions(duration = 0)
  b <- browser_contract(w, "polygon-donut")
  on.exit(b$session$close(), add = TRUE)
  b$js("var donut = document.querySelector('path.geom-polygon');
    function checkDonut() {
      const box = donut.getBBox(), d = donut.getAttribute('d');
      const at = (u,v) => new DOMPoint(box.x + u * box.width, box.y + v * box.height);
      return {
        oneMark: document.querySelectorAll('path.geom-polygon').length === 1 && donut.isConnected,
        rings: /^M[^MZ]+ZM[^MZ]+Z$/.test(d) && !/NaN|Infinity/.test(d),
        rule: donut.getAttribute('fill-rule') === 'evenodd' && getComputedStyle(donut).fillRule === 'evenodd',
        hole: !donut.isPointInFill(at(.5,.5)),
        band: donut.isPointInFill(at(.125,.875)),
        noBridge: !donut.isPointInStroke(at(.125,.875))
      };
    }")
  initial <- b$js("checkDonut()")
  expect_true(all(unlist(initial)), info = paste(names(initial)[!unlist(initial)], collapse = ", "))
  b$js("var original = donut.getAttribute('d'), panel = donut.closest('.panel');
    d3.select(panel).call(panel.__gg2d3_zoom.behavior.transform, d3.zoomIdentity.scale(1.25));")
  b$js("new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)))")
  expect_true(b$js("original !== donut.getAttribute('d')"))
  zoomed <- b$js("checkDonut()")
  expect_true(all(unlist(zoomed)), info = paste(names(zoomed)[!unlist(zoomed)], collapse = ", "))
  finish_browser_contract(b, list(initial = initial, zoomed = zoomed))
})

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
  expect_true(nzchar(result$tooltip))
  expect_equal(result$hover$x, df$x[1])
  expect_equal(result$click$x, df$x[1])
  b$js("var before=document.querySelector('path.geom-polygon').getAttribute('d'),p=document.querySelector('.panel');d3.select(p).call(p.__gg2d3_zoom.behavior.transform,d3.zoomIdentity.scale(2));")
  b$js("new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve)))")
  expect_true(b$js("before!==document.querySelector('path.geom-polygon').getAttribute('d')"))
  finish_browser_contract(b, list(paths = 2, selected = length(result$brush),
    tooltip = nzchar(result$tooltip), hover_x = result$hover$x, click_x = result$click$x,
    keys = b$js("Array.from(document.querySelectorAll('path.geom-polygon'), n => n.getAttribute('data-crosstalk-key'))"),
    zoom_changed = b$js("before !== document.querySelector('path.geom-polygon').getAttribute('d')")))
})
