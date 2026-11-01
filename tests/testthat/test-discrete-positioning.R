test_that("categorical centers and axis ranges match ggplot2's expanded built coordinates", {
  ctx <- audit_js_context("scales.js")
  df <- data.frame(x = factor(c("a", "b", "c")), y = 1:3)
  cases <- list(
    default = ggplot2::scale_x_discrete(),
    expanded = ggplot2::scale_x_discrete(expand = ggplot2::expansion(add = 2)),
    asymmetric = ggplot2::scale_x_discrete(expand = ggplot2::expansion(mult = c(0.1, 0.3), add = c(1, 2))),
    limits = ggplot2::scale_x_discrete(limits = c("c", "a")),
    retained_levels = ggplot2::scale_x_discrete(limits = c("a", "b", "c", "d"), drop = FALSE),
    subset_breaks = ggplot2::scale_x_discrete(breaks = c("a", "c"), labels = c("A", "C"))
  )
  for (name in names(cases)) {
    p <- ggplot2::ggplot(df, ggplot2::aes(x, y)) + ggplot2::geom_point() + cases[[name]]
    built <- ggplot2::ggplot_build(p)
    ir <- as_d3_ir(p)
    axis <- built$layout$panel_params[[1]]$x
    desc <- ir$scales$x
    expect_equal(desc$continuous_range, unname(axis$continuous_range), info = name)
    ctx$assign("desc", desc)
    for (range in list(c(0, 600), c(600, 0))) {
      ctx$assign("pixels", range)
      ctx$eval("var s=window.gg2d3.scales.createScale(desc,pixels);var centers=s.domain().map(x=>s(x)+s.bandwidth()/2);var actualRange=s.range();var copied=s.copy();")
      expected <- range[1] + (seq_along(desc$domain) - axis$continuous_range[1]) /
        diff(axis$continuous_range) * diff(range)
      expect_equal(unlist(ctx$get("centers")), expected, tolerance = 1e-7, info = name)
      expect_equal(ctx$get("actualRange"), range, info = name)
      expect_equal(unlist(audit_js_value(ctx, "copied.domain().map(x=>copied(x)+copied.bandwidth()/2)")), expected, tolerance = 1e-7, info = name)
    }
    if (name == "subset_breaks") {
      ctx$eval("var ax=d3.axisBottom(s);window.gg2d3.scales.applyAxisFormat(ax,desc.breaks,desc);")
      expect_equal(ctx$get("ax.tickValues()"), c("a", "c"))
      expect_equal(audit_js_value(ctx, "ax.tickFormat()('c')"), "C")
    }
  }
})

test_that("free facets, coordinate limits and flip retain panel-specific category centers", {
  df <- data.frame(f = c("A", "A", "B", "B", "B"),
                   x = c("a", "b", "c", "d", "e"), y = 1:5)
  base <- ggplot2::ggplot(df, ggplot2::aes(x, y)) + ggplot2::geom_point() +
    ggplot2::scale_x_discrete(expand = ggplot2::expansion(add = 2)) +
    ggplot2::facet_wrap(~f, scales = "free_x")
  ctx <- audit_js_context("scales.js")
  for (flipped in c(FALSE, TRUE)) {
    p <- if (flipped) base + ggplot2::coord_flip() else base
    built <- ggplot2::ggplot_build(p)
    ir <- as_d3_ir(p)
    for (i in seq_along(ir$panels)) {
      desc <- ir$panels[[i]]$x_scale
      axis <- built$layout$panel_params[[i]][[if (flipped) "y" else "x"]]
      expect_equal(desc$continuous_range, unname(axis$continuous_range))
      ctx$assign("desc", desc)
      ctx$eval("var s=window.gg2d3.scales.createScale(desc,[0,600]);var c=s.domain().map(x=>s(x)+s.bandwidth()/2);")
      expect_equal(unlist(ctx$get("c")), (seq_along(desc$domain) - axis$continuous_range[1]) /
        diff(axis$continuous_range) * 600, tolerance = 1e-7)
    }
  }
  p <- ggplot2::ggplot(df, ggplot2::aes(x, y)) + ggplot2::geom_point() +
    ggplot2::coord_cartesian(xlim = c(1.5, 3), expand = FALSE)
  ir <- as_d3_ir(p)
  expected <- ggplot2::ggplot_build(p)$layout$panel_params[[1]]$x$continuous_range
  expect_equal(ir$scales$x$continuous_range, unname(expected))
  ctx$assign("desc", ir$scales$x)
  ctx$eval("var s=window.gg2d3.scales.createScale(desc,[0,600]);")
  expect_equal(audit_js_value(ctx, "s('b')+s.bandwidth()/2"), 200)
  expect_equal(audit_js_value(ctx, "window.gg2d3.scales.bandRectBounds(s,'b',1.8,2.2)"), c(120, 280))
  ctx$eval("var ax=d3.axisBottom(s);window.gg2d3.scales.applyAxisFormat(ax,desc.breaks,desc);")
  expect_equal(ctx$get("ax.tickValues()"), c("b", "c"))
  expect_equal(audit_js_value(ctx, "ax.tickFormat()('b')"), "b")
})
