test_that("multi-variable facet_wrap works", {
  library(ggplot2)
  p <- ggplot(mtcars, aes(wt, mpg)) + geom_point() + facet_wrap(~ cyl + gear)
  ir <- as_d3_ir(p)

  expect_equal(ir$facets$type, "wrap")
  expect_true(length(ir$facets$vars) == 2)
  # Labels should be in 2 levels
  expect_equal(length(ir$facets$strips), 2)
  expect_equal(ir$facets$strips[[1]]$variable, "cyl")
  expect_equal(ir$facets$strips[[2]]$variable, "gear")
})

test_that("nested facet_grid produces multi-level strip metadata", {
  library(ggplot2)
  p <- ggplot(mtcars, aes(wt, mpg)) + 
    geom_point() + 
    facet_grid(am + vs ~ cyl)
  ir <- as_d3_ir(p)

  expect_equal(ir$facets$type, "grid")
  
  # Row strips should have 2 levels (am, vs)
  expect_equal(length(ir$facets$row_strips), 2)
  expect_equal(ir$facets$row_strips[[1]]$level, 1)
  expect_equal(ir$facets$row_strips[[2]]$level, 2)
  
  # Column strips should have 1 level (cyl)
  expect_equal(length(ir$facets$col_strips), 1)
})

test_that("facet theme elements are correctly extracted", {
  library(ggplot2)
  p <- ggplot(mtcars, aes(wt, mpg)) + 
    geom_point() + 
    facet_wrap(~ cyl) +
    theme(strip.text = element_text(angle = 45, hjust = 1))
  ir <- as_d3_ir(p)

  expect_true(!is.null(ir$theme$strip$text))
  expect_equal(ir$theme$strip$text$angle, 45)
  expect_equal(ir$theme$strip$text$hjust, 1)
})

facet_sf_square_ring <- function(xmin, ymin, xmax, ymax) {
  matrix(
    c(
      xmin, ymin,
      xmax, ymin,
      xmax, ymax,
      xmin, ymax,
      xmin, ymin
    ),
    ncol = 2,
    byrow = TRUE
  )
}

facet_panel_by_label <- function(ir, label) {
  layout <- ir$facets$layout
  panel_id <- layout[[which(vapply(layout, function(entry) {
    as.character(entry$facet) == label
  }, logical(1)))]]$PANEL
  ir$panels[[which(vapply(ir$panels, function(panel) panel$PANEL, integer(1)) == panel_id)]]
}
