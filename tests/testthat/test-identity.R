test_that("linked keys follow built source rows and aggregation is not guessed", {
  skip_if_not_installed("crosstalk")
  df <- data.frame(x = c(3, 1, 4, 2), y = c(30, 10, 40, 20), panel = c("A", "A", "B", "B"))
  p <- ggplot2::ggplot(df, ggplot2::aes(x, y)) + ggplot2::geom_line() +
    ggplot2::geom_point(data = function(d) d[c(3, 1), ], inherit.aes = FALSE, ggplot2::aes(x, y)) +
    ggplot2::geom_point(data = data.frame(x = 10, y = 20), inherit.aes = FALSE, ggplot2::aes(x, y)) +
    ggplot2::geom_smooth(method = "lm", se = FALSE) + ggplot2::facet_wrap(~panel)
  p$data <- crosstalk::SharedData$new(df, key = c("C", "A", "D", "B"), group = "identity")
  w <- suppressMessages(gg2d3(p))
  get_keys <- function(layer) vapply(layer$data, function(row) if (is.null(row$`_crosstalkKey`)) NA_character_ else row$`_crosstalkKey`, character(1))
  expect_equal(get_keys(w$x$ir$layers[[1]]), c("A", "C", "B", "D"))
  expect_equal(get_keys(w$x$ir$layers[[2]]), c("D", "C"))
  expect_true(all(is.na(get_keys(w$x$ir$layers[[3]]))))
  expect_true(all(is.na(get_keys(w$x$ir$layers[[4]]))))
  expect_equal(w$x$crosstalk_identity, "source")
  calls <- new.env(); calls$n <- 0L
  independent <- ggplot2::ggplot(df, ggplot2::aes(x, y)) +
    ggplot2::geom_point(data = function(d) { calls$n <- calls$n + 1L; d[, c("x", "y")] })
  independent$data <- crosstalk::SharedData$new(df, key = c("C", "A", "D", "B"), group = "independent")
  independent_ir <- gg2d3(independent)$x$ir
  expect_equal(calls$n, 1L)
  expect_true(all(is.na(get_keys(independent_ir$layers[[1]]))))
})

test_that("layer tooltip mapping is local, sanitized, and falls back for legacy rows", {
  ctx <- audit_js_context(c("public-data.js", "tooltip.js"))
  ctx$eval("var ir={aes_by_var:{a:'x',b:'y'}};var row={x:11,y:1,_layerVarNames:{x:'b',y:'a'},_crosstalkKey:'secret'};")
  html <- audit_js_value(ctx, "window.gg2d3.tooltip.format(row,{fields:['a','b']},ir)")
  expect_match(html, "a:</strong> 1", fixed=TRUE)
  expect_match(html, "b:</strong> 11", fixed=TRUE)
  expect_false(grepl("secret|_layer", html))
  ctx$eval("delete row._layerVarNames;")
  expect_match(audit_js_value(ctx, "window.gg2d3.tooltip.format(row,{fields:['a']},ir)"), "a:</strong> 11", fixed=TRUE)
})

test_that("linked sf source fields follow filtered and reordered original rows", {
  skip_if_not_installed("sf")
  skip_if_not_installed("geojsonsf")
  skip_if_not_installed("crosstalk")
  data <- sf::st_sf(label = c("first", "second", "third"), panel = c("B", "A", "B"),
    geometry = sf::st_sfc(sf::st_point(c(1,1)), sf::st_point(c(2,2)), sf::st_point(c(3,3)), crs = 4326))
  calls <- new.env(); calls$n <- 0L
  p <- ggplot2::ggplot(data) + ggplot2::geom_sf(data = function(d) { calls$n <- calls$n + 1L; d[c(3,1), ] }) +
    ggplot2::facet_wrap(~panel)
  p$data <- crosstalk::SharedData$new(data, key = c("a", "b", "c"), group = "identity-sf")
  ir <- gg2d3(p)$x$ir
  rows <- ir$layers[[1]]$data
  keys <- vapply(rows, `[[`, character(1), "_crosstalkKey")
  labels <- vapply(rows, `[[`, character(1), "label")
  expect_equal(setNames(labels, keys)[c("a", "c")], c(a = "first", c = "third"))
  expect_equal(calls$n, 1L)
})
