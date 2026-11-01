test_that("secondary axes display trained tick positions, labels and titles after flip and zoom", {
  skip_browser_visual_smoke()
  for (flip in c(FALSE, TRUE)) {
    p <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point() +
      ggplot2::scale_y_continuous(sec.axis = ggplot2::sec_axis(~. * 10, name = "tenfold"))
    if (flip) p <- p + ggplot2::coord_flip()
    ir <- as_d3_ir(p); meta <- ir$axes[[if (flip) "x2" else "y2"]]
    b <- browser_contract(gg2d3(p, width = 900, height = 500) |> d3_zoom() |> d3_transitions(duration = 0), paste0("secondary-",flip))
    tryCatch({
      axis <- if (flip) ".axis-top" else ".axis-right"
      labels <- unlist(b$js(paste0("Array.from(document.querySelectorAll('",axis," .tick text')).map(n=>n.textContent)")))
      expect_equal(labels, meta$labels)
      expect_equal(b$js(paste0("document.querySelector('.axis-title-secondary-",if (flip) "x" else "y", "').textContent")), "tenfold")
      expect_equal(length(labels), length(meta$breaks))
      positions <- b$js(paste0("(()=>{const p=document.querySelector('.panel'),r=p.querySelector('rect');return {w:+r.getAttribute('width'),h:+r.getAttribute('height'),ticks:Array.from(document.querySelectorAll('",axis," .tick')).map(n=>{const m=n.transform.baseVal.consolidate().matrix;return ",if (flip) "m.e" else "m.f", ";})};})()"))
      bounds <- ir$scales$y$domain
      fraction <- (meta$breaks - bounds[1]) / diff(bounds)
      expected <- if (flip) fraction * positions$w else (1 - fraction) * positions$h
      expect_lt(max(abs(unlist(positions$ticks) - expected)), 1)
      b$js("var p=document.querySelector('.panel');d3.select(p).call(p.__gg2d3_zoom.behavior.transform,d3.zoomIdentity.scale(2));")
      expect_true(b$js(paste0("Array.from(document.querySelectorAll('",axis," .tick text')).every(n=>n.textContent.length>0)")))
      assert_no_browser_visual_errors(b$logs)
    }, finally = b$session$close())
  }
  p <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point() +
    ggplot2::facet_wrap(~cyl, scales = "free_y") +
    ggplot2::scale_y_continuous(sec.axis = ggplot2::sec_axis(~. * 10, name = "tenfold"))
  ir <- as_d3_ir(p)
  b <- browser_contract(gg2d3(p), "secondary-facets")
  tryCatch({
    for (panel in ir$panels) {
      selector <- paste0(".secondary-axes[data-panel='", panel$PANEL, "'] .axis-right .tick text")
      labels <- unlist(b$js(paste0("Array.from(document.querySelectorAll(\"", selector, "\")).map(n=>n.textContent)")))
      expect_equal(labels, panel$y2$labels)
    }
    assert_no_browser_visual_errors(b$logs)
  }, finally = b$session$close())

})
