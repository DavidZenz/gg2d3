test_that("structural IR errors fail at the public entry point", {
  good <- as_d3_ir(ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point())
  mutations <- list(
    scales = function(ir) {ir$scales <- NULL; ir},
    layers = function(ir) {ir$layers <- NULL; ir},
    scale_type = function(ir) {ir$scales <- 1; ir},
    x = function(ir) {ir$scales$x <- NULL; ir},
    y = function(ir) {ir$scales$y <- NULL; ir},
    geom = function(ir) {ir$layers[[1]]$geom <- NULL; ir},
    geom_type = function(ir) {ir$layers[[1]]$geom <- 42; ir},
    row_type = function(ir) {ir$layers[[1]]$data <- data.frame(x = 1); ir},
    position_space = function(ir) {ir$scales$x$position_space <- "data"; ir},
    sigma = function(ir) {ir$scales$x$sigma <- -1; ir},
    base = function(ir) {ir$scales$x$base <- 1; ir},
    categories = function(ir) {ir$scales$x <- list(type = "categorical", position_space = "built", domain = c("a", "a")); ir}
  )
  for (name in names(mutations)) expect_error(gg2d3(mutations[[name]](good)), info = name)
  expect_identical(validate_ir(good), good)
})

test_that("legacy scale validation and optional metadata diagnostics remain explicit", {
  ir <- list(scales = list(x = list(type = "continuous", domain = c(1, 10)),
                          y = list(type = "continuous", domain = c(0, 1))), layers = list())
  bad <- ir; bad$scales$x$transform <- "log10"; bad$scales$x$domain <- c(-1, 1)
  expect_error(validate_ir(bad), "non-positive")
  ir$layers <- list(list(geom = "future", data = list()))
  expect_warning(validate_ir(ir), "unrecognized geom")
  ir$layers <- list(); ir$guides <- list(list(type = "legend", keys = list()))
  expect_warning(validate_ir(ir), "no keys")
  ir$guides <- list(list(type = "colorbar", keys = list(list(value = 1)), colors = "red"))
  expect_warning(validate_ir(ir), "insufficient colors")
})


test_that("versioned panel definitions cannot omit or misidentify referenced panels", {
  ir <- as_d3_ir(ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point())
  for (panels in list(NULL, list(), 1, data.frame(PANEL = 1), list("bad"))) {
    invalid <- ir; invalid$panels <- panels
    expect_error(gg2d3(invalid), "panel definitions")
  }
  invalid <- ir; invalid$layers[[1]]$data[[1]]$PANEL <- 999L
  expect_error(gg2d3(invalid), "unknown PANEL")
  invalid <- ir; invalid$panels[[1]]$PANEL <- NA_integer_
  expect_error(gg2d3(invalid), "panel identifiers")
  faceted <- as_d3_ir(ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point() + ggplot2::facet_wrap(~cyl))
  faceted$layers[[1]]$data[[1]]$PANEL <- NULL
  expect_error(gg2d3(faceted), "missing PANEL")
  invalid <- ir; invalid$scales$x$continuous_range <- c(1, Inf)
  expect_error(gg2d3(invalid), "continuous_range")
  legacy <- list(scales=list(x=list(type="continuous",domain=c(0,1)),y=list(type="continuous",domain=c(0,1))),layers=list())
  expect_identical(validate_ir(legacy), legacy)
})
