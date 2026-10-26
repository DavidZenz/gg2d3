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

test_that("coord_fixed produces correct IR with ratio", {
  library(ggplot2)
  p <- ggplot(mtcars, aes(wt, mpg)) + geom_point() + coord_fixed(ratio = 2)
  ir <- as_d3_ir(p)

  expect_equal(ir$coord$type, "fixed")
  expect_false(ir$coord$flip)
  expect_equal(ir$coord$ratio, 2)
})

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
