if (!isNamespaceLoaded("gg2d3")) pkgload::load_all(quiet = TRUE)

test_that("HARD-02 gg2d3_calc_element returns fallback on missing element", {
  p <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point()
  theme <- gg2d3_plot_theme(p)

  expect_equal(gg2d3_calc_element("not.a.real.element", theme, default = "fallback"), "fallback")
  expect_equal(gg2d3_calc_element("legend.position", NULL, default = "right"), "right")
})

test_that("HARD-02 gg2d3_continuous_range reads expanded range", {
  p <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point()
  panel_axis <- gg2d3_panel_axis(ggplot2::ggplot_build(p)$layout$panel_params[[1]], "x")

  continuous_range <- gg2d3_continuous_range(panel_axis)

  expect_type(continuous_range, "double")
  expect_length(continuous_range, 2L)
})
