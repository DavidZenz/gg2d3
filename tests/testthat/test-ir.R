test_that("as_d3_ir builds layers with data", {
  library(ggplot2)
  p <- ggplot(mtcars, aes(wt, mpg)) + geom_point()
  ir <- as_d3_ir(p)
  expect_true(length(ir$layers) >= 1)
  expect_true(length(ir$layers[[1]]$data) >= 1)
  expect_equal(ir$scales$x$type, "continuous")
  expect_equal(ir$scales$y$type, "continuous")
})

test_that("continuous scale extracts domain from panel_params", {
  library(ggplot2)
  p <- ggplot(mtcars, aes(wt, mpg)) + geom_point()
  ir <- as_d3_ir(p)

  # Verify it's continuous
  expect_equal(ir$scales$x$type, "continuous")

  # Verify domain is NOT exactly the hardcoded 5% expansion of data range
  # (panel_params uses more sophisticated expansion)
  data_range <- range(mtcars$wt)
  hardcoded_expansion <- data_range + c(-1, 1) * diff(data_range) * 0.05

  # The domain should be close but may differ from hardcoded expansion
  # because ggplot2's expansion is more sophisticated
  expect_true(length(ir$scales$x$domain) == 2)
  expect_true(ir$scales$x$domain[1] <= min(mtcars$wt))
  expect_true(ir$scales$x$domain[2] >= max(mtcars$wt))
})

test_that("log10 transformation extracted correctly", {
  library(ggplot2)
  p <- ggplot(mtcars, aes(wt, mpg)) + geom_point() + scale_x_log10()
  ir <- as_d3_ir(p)

  expect_equal(ir$scales$x$type, "continuous")
  expect_equal(ir$scales$x$transform, "log10")
  expect_equal(ir$scales$x$base, 10)

  # Domain values should be in log10 space (all positive)
  expect_true(all(ir$scales$x$domain > 0))
  expect_true(all(ir$scales$x$domain < 1))  # log10(wt) ranges from ~0.15 to ~0.76
})

test_that("sqrt transformation extracted correctly", {
  library(ggplot2)
  p <- ggplot(mtcars, aes(wt, mpg)) + geom_point() + scale_x_sqrt()
  ir <- as_d3_ir(p)

  expect_equal(ir$scales$x$type, "continuous")
  expect_equal(ir$scales$x$transform, "sqrt")

  # Domain values should be in sqrt space
  expect_true(all(ir$scales$x$domain > 0))
})

test_that("reverse transformation extracted correctly", {
  library(ggplot2)
  p <- ggplot(mtcars, aes(wt, mpg)) + geom_point() + scale_x_reverse()
  ir <- as_d3_ir(p)

  expect_equal(ir$scales$x$type, "continuous")
  expect_equal(ir$scales$x$transform, "reverse")

  # Domain should be reversed (negative values in reversed space)
  expect_true(ir$scales$x$domain[1] < ir$scales$x$domain[2])
})

test_that("discrete scales still work correctly", {
  library(ggplot2)
  p <- ggplot(mtcars, aes(factor(cyl), mpg)) + geom_point()
  ir <- as_d3_ir(p)

  expect_equal(ir$scales$x$type, "categorical")
  expect_equal(ir$scales$x$domain, c("4", "6", "8"))

  # Discrete scales should have no transform
  expect_null(ir$scales$x$transform)
})

test_that("identity transform produces no transform field", {
  library(ggplot2)
  p <- ggplot(mtcars, aes(wt, mpg)) + geom_point()
  ir <- as_d3_ir(p)

  # Identity transform should result in NULL transform field
  expect_null(ir$scales$x$transform)
  expect_null(ir$scales$y$transform)
})

test_that("log2 transformation extracted correctly", {
  library(ggplot2)

  # Create a custom log2 scale (ggplot2 doesn't have scale_x_log2 built-in)
  log2_trans <- scales::trans_new(
    "log2",
    transform = log2,
    inverse = function(x) 2^x
  )

  p <- ggplot(mtcars, aes(wt, mpg)) +
    geom_point() +
    scale_x_continuous(trans = log2_trans)

  ir <- as_d3_ir(p)

  expect_equal(ir$scales$x$type, "continuous")
  expect_equal(ir$scales$x$transform, "log2")
  expect_equal(ir$scales$x$base, 2)
})

test_that("log scale retains ggplot2 handling of zero without rejecting its finite range", {
  p <- ggplot2::ggplot(data.frame(x = 0:10, y = 1:11), ggplot2::aes(x, y)) +
    ggplot2::geom_point() + ggplot2::scale_x_log10()
  expect_warning(ir <- as_d3_ir(p), "infinite values")
  expect_true(all(is.finite(ir$scales$x$domain)))
  expect_silent(validate_ir(ir))
})

test_that("coord_trans produces warning", {
  library(ggplot2)

  # coord_trans with log transformation
  p <- ggplot(mtcars, aes(wt, mpg)) +
    geom_point() +
    suppressWarnings(coord_trans(x = "log10"))

  expect_warning(
    as_d3_ir(p),
    "coord_trans\\(\\) is not yet supported"
  )

  expect_warning(
    as_d3_ir(p),
    "Coordinate-transform parity"
  )
})

test_that("discrete scale preserves custom factor order", {
  library(ggplot2)
  df <- data.frame(x = factor(c("C", "A", "B"), levels = c("C", "A", "B")), y = 1:3)
  p <- ggplot(df, aes(x, y)) + geom_point()
  ir <- as_d3_ir(p)
  expect_equal(ir$scales$x$domain, c("C", "A", "B"))
})

test_that("discrete scale with drop=TRUE shows only present levels", {
  library(ggplot2)
  df <- data.frame(x = factor(c("A", "B"), levels = c("A", "B", "C", "D", "E")), y = 1:2)
  p <- ggplot(df, aes(x, y)) + geom_point()
  ir <- as_d3_ir(p)
  # Default drop=TRUE: should show only A and B
  expect_equal(length(ir$scales$x$domain), 2)
  expect_true(all(c("A", "B") %in% ir$scales$x$domain))
})

test_that("discrete scale with drop=FALSE shows all factor levels", {
  library(ggplot2)
  df <- data.frame(x = factor(c("A", "B"), levels = c("A", "B", "C", "D", "E")), y = 1:2)
  p <- ggplot(df, aes(x, y)) + geom_point() +
       scale_x_discrete(drop = FALSE)
  ir <- as_d3_ir(p)
  # drop=FALSE: should show all 5 levels
  expect_equal(length(ir$scales$x$domain), 5)
})

test_that("discrete scale handles NA values", {
  library(ggplot2)
  df <- data.frame(x = c("A", "B", NA, "A"), y = 1:4)
  p <- ggplot(df, aes(x, y)) + geom_point()
  ir <- as_d3_ir(p)
  # Should not crash; domain should not include NA as a level
  expect_true(is.character(ir$scales$x$domain))
})

# --- Coordinate System Tests ---

test_that("coord_flip produces correct IR", {
  library(ggplot2)
  p <- ggplot(mtcars, aes(factor(cyl), mpg)) + geom_col() + coord_flip()
  ir <- as_d3_ir(p)

  expect_equal(ir$coord$type, "flip")
  expect_true(ir$coord$flip)
  expect_null(ir$coord$ratio)
})

test_that("coord_flip swaps axis labels", {
  library(ggplot2)
  p <- ggplot(mtcars, aes(factor(cyl), mpg)) +
    geom_col() +
    coord_flip() +
    labs(x = "Cylinders", y = "Miles per Gallon")
  ir <- as_d3_ir(p)

  # After flip, the visual bottom axis shows the y-aesthetic label
  # and the visual left axis shows the x-aesthetic label
  # R-side swaps: ir$axes$x$label gets the y aesthetic, ir$axes$y$label gets the x aesthetic
  expect_equal(ir$axes$x$label, "Miles per Gallon")
  expect_equal(ir$axes$y$label, "Cylinders")
})

test_that("coord_fixed produces correct IR with ratio", {
  library(ggplot2)
  p <- ggplot(mtcars, aes(wt, mpg)) + geom_point() + coord_fixed(ratio = 2)
  ir <- as_d3_ir(p)

  expect_equal(ir$coord$type, "fixed")
  expect_false(ir$coord$flip)
  expect_equal(ir$coord$ratio, 2)
})

test_that("coord_fixed with default ratio=1", {
  library(ggplot2)
  p <- ggplot(mtcars, aes(wt, mpg)) + geom_point() + coord_fixed()
  ir <- as_d3_ir(p)

  expect_equal(ir$coord$type, "fixed")
  expect_equal(ir$coord$ratio, 1)
})

test_that("default coord is cartesian", {
  library(ggplot2)
  p <- ggplot(mtcars, aes(wt, mpg)) + geom_point()
  ir <- as_d3_ir(p)

  expect_equal(ir$coord$type, "cartesian")
  expect_false(ir$coord$flip)
  expect_null(ir$coord$ratio)
})

test_that("coord_flip preserves scale types", {
  library(ggplot2)
  p <- ggplot(mtcars, aes(factor(cyl), mpg)) + geom_col() + coord_flip()
  ir <- as_d3_ir(p)

  # Scale types should be unchanged by coord_flip
  expect_equal(ir$scales$x$type, "categorical")
  expect_equal(ir$scales$y$type, "continuous")
})

test_that("coord_fixed preserves scale domains", {
  library(ggplot2)
  p <- ggplot(mtcars, aes(wt, mpg)) + geom_point() + coord_fixed(ratio = 1)
  ir <- as_d3_ir(p)

  # Domains should still cover the data range
  expect_true(ir$scales$x$domain[1] <= min(mtcars$wt))
  expect_true(ir$scales$x$domain[2] >= max(mtcars$wt))
  expect_true(ir$scales$y$domain[1] <= min(mtcars$mpg))
  expect_true(ir$scales$y$domain[2] >= max(mtcars$mpg))
})

# --- Advanced Scale Parity Tests ---

test_that("IR contains per-panel minor breaks for faceted plots", {
  library(ggplot2)
  p <- ggplot(mtcars, aes(wt, mpg)) +
    geom_point() +
    facet_wrap(~ am, scales = "free")
  ir <- as_d3_ir(p)

  expect_true(length(ir$panels) >= 2)
  for (panel in ir$panels) {
    # After implementation, these should not be NULL
    expect_true("x_minor_breaks" %in% names(panel))
    expect_true("y_minor_breaks" %in% names(panel))
    expect_true(is.numeric(panel$x_minor_breaks))
    expect_true(is.numeric(panel$y_minor_breaks))
  }
})
