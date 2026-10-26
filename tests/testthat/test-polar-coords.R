library(ggplot2)

test_that("coord_polar with custom parameters is captured", {
  p <- ggplot(mtcars, aes(x = factor(1), fill = factor(cyl))) +
    geom_bar(width = 1) +
    coord_polar(theta = "x", start = pi/2, direction = -1)
  ir <- as_d3_ir(p)

  expect_equal(ir$coord$type, "polar")
  expect_equal(ir$coord$theta, "x")
  expect_equal(ir$coord$start, pi/2)
  expect_equal(ir$coord$direction, -1)
})
