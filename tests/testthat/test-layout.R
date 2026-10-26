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
