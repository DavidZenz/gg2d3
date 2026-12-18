if (!isNamespaceLoaded("gg2d3")) pkgload::load_all(quiet = TRUE)

library(ggplot2)

expect_valid_ir <- function(ir) {
  expect_silent(validate_ir(ir))
  TRUE
}

expect_polygon_ir <- function(plot) {
  ir <- as_d3_ir(plot)
  expect_true(expect_valid_ir(ir))
  layer <- ir$layers[[1]]
  expect_equal(layer$geom, "polygon")
  expect_true(length(layer$data) > 0L)
  layer
}

expect_polygon_row_fields <- function(rows, fields) {
  for (row in rows) {
    expect_true(all(fields %in% names(row)))
  }
}

row_values <- function(rows, field) {
  vapply(rows, function(row) row[[field]], rows[[1]][[field]])
}

row_has_field <- function(rows, field) {
  vapply(rows, function(row) field %in% names(row), logical(1))
}

rows_for <- function(rows, field, value) {
  rows[vapply(rows, function(row) identical(row[[field]], value), logical(1))]
}

polygon_required_fields <- c(
  "PANEL", "x", "y", "group", "fill", "colour", "alpha", "linewidth", "linetype"
)

test_that("POLY-01 preserves row order within each polygon group", {
  grouped_data <- data.frame(
    polygon = rep(c("a", "b"), each = 5),
    vertex = rep(1:5, 2),
    x = c(0, 2, 1, -0.5, 0.5, 4, 6, 5, 3.5, 4.5),
    y = c(0, 0, 1.5, 0.75, 0.25, 1, 1, 2.5, 1.75, 1.25)
  )

  layer <- expect_polygon_ir(
    ggplot(grouped_data, aes(x, y, group = polygon, fill = polygon)) +
      geom_polygon(colour = "#283618", alpha = 0.8, linewidth = 0.9, linetype = "solid")
  )

  expect_polygon_row_fields(layer$data, polygon_required_fields)
  group_ids <- unique(row_values(layer$data, "group"))
  expect_equal(length(group_ids), 2L)

  first_group_rows <- rows_for(layer$data, "group", group_ids[[1]])
  second_group_rows <- rows_for(layer$data, "group", group_ids[[2]])

  expect_equal(as.numeric(row_values(first_group_rows, "x")), grouped_data$x[grouped_data$polygon == "a"])
  expect_equal(as.numeric(row_values(first_group_rows, "y")), grouped_data$y[grouped_data$polygon == "a"])
  expect_equal(as.numeric(row_values(second_group_rows, "x")), grouped_data$x[grouped_data$polygon == "b"])
  expect_equal(as.numeric(row_values(second_group_rows, "y")), grouped_data$y[grouped_data$polygon == "b"])
})

test_that("GEOM-02 keeps the donut's ordered rings and polygon fill rule", {
  for (rule in c("evenodd", "winding")) {
    plot <- phase61_polygon_donut_plot()
    plot$layers[[1]]$geom_params$rule <- rule
    built <- ggplot_build(plot)$data[[1]]
    layer <- expect_polygon_ir(plot)
    expect_identical(layer$params$rule, rule)
    expect_equal(vapply(layer$data, function(row) if (is.null(row$subgroup)) "" else row$subgroup, character(1)),
                 as.character(built$subgroup))
    for (field in c("x", "y", "group", "PANEL")) {
      expect_equal(as.numeric(row_values(layer$data, field)), as.numeric(built[[field]]))
    }
  }
})

test_that("polygon metadata stays out of point payloads", {
  plot <- phase61_polygon_donut_plot()
  points <- as_d3_ir(plot + geom_point())$layers[[2]]
  expect_false(any(row_has_field(points$data, "subgroup")))
  expect_null(points$params$rule)
})

test_that("GEOM-02 preserves repeated ring vertices and reversed row order as ordinary polygon input", {
  polygon_data <- data.frame(
    vertex = 5:1,
    x = c(0, 0, 4, 4, 0),
    y = c(0, 4, 4, 0, 0)
  )
  plot <- ggplot(polygon_data, aes(x, y)) +
    geom_polygon(fill = "#b7e4c7", colour = "#1b4332")
  built <- ggplot2::ggplot_build(plot)$data[[1]]

  layer <- expect_polygon_ir(plot)

  expect_equal(as.numeric(row_values(layer$data, "x")), built$x)
  expect_equal(as.numeric(row_values(layer$data, "y")), built$y)
  expect_equal(as.numeric(row_values(layer$data, "x")), polygon_data$x)
  expect_equal(as.numeric(row_values(layer$data, "y")), polygon_data$y)
})

test_that("GEOM-02 preserves missing coordinate rows for renderer-side finite filtering", {
  polygon_data <- data.frame(
    shape = "missing",
    x = c(0, 1, NA, 0),
    y = c(0, 0, 1, 1)
  )
  plot <- ggplot(polygon_data, aes(x, y, group = shape)) +
    geom_polygon(fill = "#f2cc8f", colour = "#3d405b")
  built <- ggplot2::ggplot_build(plot)$data[[1]]

  layer <- expect_polygon_ir(plot)

  expect_true(any(is.na(built$x) | is.na(built$y)))
  expect_equal(as.numeric(row_values(layer$data, "x")), built$x)
  expect_equal(as.numeric(row_values(layer$data, "y")), built$y)
})

test_that("GEOM-02 classifies self-crossing and too-small polygons without topology repair", {
  self_crossing <- data.frame(
    shape = "bow",
    x = c(0, 2, 0, 2),
    y = c(0, 2, 2, 0)
  )
  too_small <- data.frame(
    shape = "few",
    x = c(0, 1),
    y = c(0, 1)
  )

  self_layer <- expect_polygon_ir(
    ggplot(self_crossing, aes(x, y, group = shape)) +
      geom_polygon(fill = "#cdb4db", colour = "#3c096c")
  )
  small_layer <- expect_polygon_ir(
    ggplot(too_small, aes(x, y, group = shape)) +
      geom_polygon(fill = "#ffc8dd", colour = "#590d22")
  )

  expect_equal(as.numeric(row_values(self_layer$data, "x")), self_crossing$x)
  expect_equal(as.numeric(row_values(self_layer$data, "y")), self_crossing$y)
  expect_equal(length(small_layer$data), 2L)
  expect_equal(as.numeric(row_values(small_layer$data, "x")), too_small$x)
  expect_equal(as.numeric(row_values(small_layer$data, "y")), too_small$y)
})
