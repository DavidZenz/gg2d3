test_that("Discrete colour legend structure", {
  library(ggplot2)

  p <- ggplot(iris, aes(Sepal.Length, Sepal.Width, color = Species)) + geom_point()
  ir <- as_d3_ir(p)

  # Should have exactly one guide
  expect_equal(length(ir$guides), 1)

  # Guide should be type "legend" (discrete)
  expect_equal(ir$guides[[1]]$type, "legend")

  # Should have 3 keys (setosa, versicolor, virginica)
  expect_equal(length(ir$guides[[1]]$keys), 3)

  # Each key should have label and colour fields
  expect_true(all(sapply(ir$guides[[1]]$keys, function(k) "label" %in% names(k))))
  expect_true(all(sapply(ir$guides[[1]]$keys, function(k) "colour" %in% names(k))))

  # Colors should be valid hex strings (start with "#")
  colors <- sapply(ir$guides[[1]]$keys, function(k) k$colour)
  expect_true(all(grepl("^#", colors)))
})

test_that("Continuous colour legend (colorbar)", {
  library(ggplot2)

  p <- ggplot(iris, aes(Sepal.Length, Sepal.Width, color = Petal.Length)) + geom_point()
  ir <- as_d3_ir(p)

  # Should have colorbar guide
  expect_equal(length(ir$guides), 1)
  expect_equal(ir$guides[[1]]$type, "colorbar")

  # Should have colors array with many stops (>= 20)
  expect_true(is.character(ir$guides[[1]]$colors))
  expect_true(length(ir$guides[[1]]$colors) >= 20)

  # All colors should be hex strings
  expect_true(all(grepl("^#", ir$guides[[1]]$colors)))
})

test_that("Size legend", {
  library(ggplot2)

  p <- ggplot(iris, aes(Sepal.Length, Sepal.Width, size = Petal.Length)) + geom_point()
  ir <- as_d3_ir(p)

  # Should have guide
  expect_true(length(ir$guides) >= 1)

  # Guide type depends on whether continuous size produces legend or colorbar
  # Typically it's a legend with discrete size breaks
  size_guide <- ir$guides[[1]]

  # Keys should have size field with numeric values
  if (length(size_guide$keys) > 0) {
    expect_true(all(sapply(size_guide$keys, function(k) "size" %in% names(k))))
    sizes <- sapply(size_guide$keys, function(k) k$size)
    expect_true(is.numeric(sizes))
  }
})

test_that("Shape legend", {
  library(ggplot2)

  p <- ggplot(iris, aes(Sepal.Length, Sepal.Width, shape = Species)) + geom_point()
  ir <- as_d3_ir(p)

  # Should have guide with shape keys
  expect_equal(length(ir$guides), 1)

  shape_guide <- ir$guides[[1]]
  expect_equal(shape_guide$type, "legend")

  # Keys should have shape field
  expect_true(all(sapply(shape_guide$keys, function(k) "shape" %in% names(k))))
})

test_that("No legend when legend.position = none", {
  library(ggplot2)

  p <- ggplot(iris, aes(Sepal.Length, Sepal.Width, color = Species)) +
    geom_point() +
    theme(legend.position = "none")
  ir <- as_d3_ir(p)

  # Should have no guides
  expect_equal(length(ir$guides), 0)
})

test_that("Guide title from scale name", {
  library(ggplot2)

  p <- ggplot(iris, aes(Sepal.Length, Sepal.Width, color = Species)) +
    geom_point() +
    scale_color_discrete(name = "Flower Species")
  ir <- as_d3_ir(p)

  # Guide title should match scale name
  expect_equal(ir$guides[[1]]$title, "Flower Species")
})

test_that("Alpha aesthetic legend", {
  library(ggplot2)

  p <- ggplot(iris, aes(Sepal.Length, Sepal.Width, alpha = Petal.Length)) + geom_point()
  ir <- as_d3_ir(p)

  # Alpha may or may not produce a guide depending on ggplot2 defaults
  # This test just ensures IR extraction doesn't crash
  expect_true(is.list(ir$guides))

  # If alpha guide exists, verify structure
  if (length(ir$guides) > 0) {
    alpha_guide <- ir$guides[[1]]
    expect_true(alpha_guide$type %in% c("legend", "colorbar"))
  }
})

test_that("interactive legend contract: handles NA values in discrete scales", {
  library(ggplot2)
  df <- data.frame(x = 1:4, y = 1:4, g = c("A", "B", "A", NA))
  p <- ggplot(df, aes(x, y, colour = g)) + geom_point()
  ir <- as_d3_ir(p)

  expect_equal(length(ir$guides), 1)
  guide <- ir$guides[[1]]

  # ggplot2 usually includes (NA) in the legend if present in data
  # The interaction contract should still provide a stable 'value' for it
  labels <- sapply(guide$keys, function(k) k$label)
  values <- sapply(guide$keys, function(k) k$value)

  expect_true(any(is.na(labels)) || any(labels == "NA"))
  # Even for NA labels, we want a usable value or at least no crash
  expect_equal(length(values), length(labels))
})
