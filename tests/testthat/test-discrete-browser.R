test_that("DOM categorical positions follow built panel coordinates", {
  skip_browser_visual_smoke()
  df <- data.frame(f = c("A", "A", "B", "B", "B"), x = c("a", "b", "c", "d", "e"), y = 1:5)
  base <- ggplot2::ggplot(df, ggplot2::aes(x, y)) + ggplot2::geom_point() +
    ggplot2::scale_x_discrete(expand = ggplot2::expansion(add = 2))
  cases <- list(expanded = base, limits = base + ggplot2::coord_cartesian(xlim = c(1.5, 3), expand = FALSE),
                free = base + ggplot2::facet_wrap(~f, scales = "free_x"),
                flipped = base + ggplot2::facet_wrap(~f, scales = "free_x") + ggplot2::coord_flip())
  for (name in names(cases)) {
    plot <- cases[[name]]
    built <- ggplot2::ggplot_build(plot)
    flipped <- name == "flipped"
    browser <- browser_contract(gg2d3(plot, width = 900, height = 500), paste0("categorical-", name))
    tryCatch({
      panels <- browser$js("Array.from(document.querySelectorAll('.panel')).map(p=>{let r=p.querySelector('rect');return {w:+r.getAttribute('width'),h:+r.getAttribute('height'),positions:Array.from(p.querySelectorAll('circle.geom-point')).map(n=>({x:+n.getAttribute('cx'),y:+n.getAttribute('cy')}))};})")
      for (i in seq_along(panels)) {
        rows <- built$data[[1]][as.integer(built$data[[1]]$PANEL) == i, ]
        axis <- built$layout$panel_params[[i]][[if (flipped) "y" else "x"]]
        panel <- panels[[i]]
        relative <- (as.numeric(rows$x) - axis$continuous_range[1]) / diff(axis$continuous_range)
        expected <- if (flipped) (1 - relative) * panel$h else relative * panel$w
        actual <- vapply(panel$positions, `[[`, numeric(1), if (flipped) "y" else "x")
        expect_lt(max(abs(actual - expected)), 1, label = name)
      }
      if (name == "limits") {
        labels <- unlist(browser$js("Array.from(document.querySelectorAll('.axis-bottom .tick text')).map(n=>n.textContent)"))
        expect_equal(labels, c("b", "c"))
        expect_true(browser$js("(()=>{const p=document.querySelector('.panel'),w=+p.querySelector('rect').getAttribute('width');const lines=Array.from(p.querySelectorAll(':scope > line')).filter(n=>n.getAttribute('x1')===n.getAttribute('x2'));return lines.length===2 && lines.every(n=>+n.getAttribute('x1')>=0 && +n.getAttribute('x1')<=w)})()"))
      }
      finish_browser_contract(browser, list(case = name))
    }, finally = browser$session$close())
  }
})
