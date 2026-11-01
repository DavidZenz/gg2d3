test_that("IR contains subtitle and caption", {
  library(ggplot2)

  p <- ggplot(mtcars, aes(wt, mpg)) +
    geom_point() +
    labs(title = "Title", subtitle = "Subtitle", caption = "Caption")
  ir <- as_d3_ir(p)

  # Check that subtitle and caption are extracted correctly
  expect_equal(ir$subtitle, "Subtitle")
  expect_equal(ir$caption, "Caption")
})

test_that("secondary axes retain their labels and enabled status", {
  p <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point() +
    ggplot2::scale_y_continuous(sec.axis = ggplot2::sec_axis(~. * 1.6, name = "km/l"))
  ir <- as_d3_ir(p)
  expect_true(ir$axes$y2$enabled)
})


test_that("secondary axes use trained ggplot2 breaks and labels, including flip", {
  for (flip in c(FALSE, TRUE)) for (trans in c("identity", "log10")) {
    p <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point() +
      ggplot2::scale_y_continuous(trans = trans, sec.axis = ggplot2::sec_axis(~. * 10, name = "tenfold"))
    if (flip) p <- p + ggplot2::coord_flip()
    built <- ggplot2::ggplot_build(p); ir <- as_d3_ir(p)
    expected <- built$layout$panel_params[[1]][[if (flip) "x.sec" else "y.sec"]]
    actual <- ir$axes[[if (flip) "x2" else "y2"]]
    keep <- !is.na(expected$get_breaks()) & !is.na(expected$get_labels())
    expect_equal(actual$breaks, unname(expected$get_breaks()[keep]))
    expect_equal(actual$labels, unname(expected$get_labels()[keep]))
    expect_equal(actual$label, "tenfold")
  }
})
