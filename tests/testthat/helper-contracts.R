# Test the serialized boundary, rather than internal helper call structure.
expect_layer_contract <- function(plot, geom, fields, case) {
  built <- ggplot2::ggplot_build(plot)$data[[1]]
  ir <- as_d3_ir(plot)
  layer <- ir$layers[[1]]
  expect_equal(layer$geom, geom, info = case)
  expect_equal(length(layer$data), nrow(built), info = case)
  expect_true(all(vapply(layer$data, function(row) all(fields %in% names(row)), logical(1))), info = case)
  numeric_fields <- fields[vapply(built[fields], function(x) is.numeric(x) && !inherits(x, "mapped_discrete"), logical(1))]
  actual <- lapply(numeric_fields, function(field) as.numeric(unlist(lapply(layer$data, `[[`, field))))
  expected <- lapply(numeric_fields, function(field) as.numeric(unlist(built[[field]])))
  expect_equal(actual, expected, info = case)
  invisible(ir)
}
