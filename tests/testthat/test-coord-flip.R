library(ggplot2)

test_that("coord_flip swaps axis labels correctly", {
  p <- ggplot(mtcars, aes(factor(cyl), mpg)) +
    geom_boxplot() +
    coord_flip()
  ir <- as_d3_ir(p)

  expect_equal(ir$coord$type, "flip")
  expect_true(ir$coord$flip)

  # In ggplot2: x = factor(cyl), y = mpg
  # After coord_flip: x visual axis (bottom) should show y aesthetic (mpg)
  #                  y visual axis (left) should show x aesthetic (cyl)
  expect_equal(ir$axes$x$label, "mpg")
  expect_equal(ir$axes$y$label, "factor(cyl)")

  # Tick labels must match the displayed (post-flip) axes too, otherwise the
  # layout under-allocates left-margin and the y-axis title overlaps tick
  # labels. Bug from Phase 19 pkgdown inspection.
  # Bottom (x) axis = continuous mpg → numeric tick labels.
  # Left (y) axis = factor(cyl) → "4", "6", "8".
  expect_setequal(ir$axes$y$tickLabels, c("4", "6", "8"))
  expect_true(all(grepl("^[0-9.]+$", ir$axes$x$tickLabels)))
})
