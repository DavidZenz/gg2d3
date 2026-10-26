library(ggplot2)

test_that("Date x-axis produces temporal scale with ms domain", {
  df <- data.frame(
    date = as.Date(c("2024-01-01", "2024-06-01", "2024-12-31")),
    y = c(1, 5, 3)
  )
  p <- ggplot(df, aes(date, y)) + geom_point()
  ir <- as_d3_ir(p)

  expect_equal(ir$scales$x$type, "continuous")
  expect_equal(ir$scales$x$transform, "date")

  # Domain should be in milliseconds (Date epoch = days * 86400000)
  expect_true(all(ir$scales$x$domain > 1e12))
  # Breaks should also be in ms
  expect_gt(length(ir$scales$x$breaks), 0)
  expect_true(all(ir$scales$x$breaks > 1e12))
  # Data values should be in ms
  expect_true(ir$layers[[1]]$data[[1]]$x > 1e12)
})

test_that("POSIXct x-axis produces temporal scale with ms domain", {
  df <- data.frame(
    time = as.POSIXct(c("2024-01-01 10:00", "2024-01-01 14:00"), tz = "UTC"),
    y = c(1, 2)
  )
  p <- ggplot(df, aes(time, y)) + geom_point()
  ir <- as_d3_ir(p)

  expect_equal(ir$scales$x$type, "continuous")
  expect_equal(ir$scales$x$transform, "time")
  expect_true(all(ir$scales$x$domain > 1e12))
  expect_gt(length(ir$scales$x$breaks), 0)
  expect_true(all(ir$scales$x$breaks > 1e12))
})

test_that("timezone extracted from scale_x_datetime", {
  df <- data.frame(
    time = as.POSIXct(c("2024-01-01 10:00", "2024-01-01 14:00"), tz = "America/New_York"),
    y = c(1, 2)
  )
  p <- ggplot(df, aes(time, y)) + geom_point() +
    scale_x_datetime(timezone = "America/New_York")
  ir <- as_d3_ir(p)

  expect_equal(ir$scales$x$timezone, "America/New_York")
})

test_that("date_labels format pattern extracted", {
  df <- data.frame(
    date = as.Date(c("2024-01-01", "2024-06-01")),
    y = c(1, 2)
  )
  p <- ggplot(df, aes(date, y)) + geom_point() +
    scale_x_date(date_labels = "%Y-%m-%d")
  ir <- as_d3_ir(p)

  expect_equal(ir$scales$x$format, "%Y-%m-%d")
})
