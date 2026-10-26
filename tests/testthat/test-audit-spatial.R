test_that("backend errors retain their cause instead of rejecting every geometry", {
  skip_if_not_installed("sf")
  skip_if_not_installed("geojsonsf")
  testthat::local_mocked_bindings(
    st_is_valid = function(...) stop("simulated missing backend library"),
    .package = "sf"
  )
  geometry <- sf::st_sfc(sf::st_point(c(1, 2)), crs = 4326)
  error <- tryCatch(prepare_sf_geometry_ir(data.frame(geometry = geometry)),
                    error = identity)
  expect_s3_class(error, "gg2d3_spatial_backend_error")
  expect_match(conditionMessage(error), "simulated missing backend library")
  expect_match(conditionMessage(error$parent), "simulated missing backend library")
})
