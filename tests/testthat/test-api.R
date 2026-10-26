test_that("widget construction preserves dimensions, mappings and static defaults", {
  p <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg, colour = factor(cyl))) + ggplot2::geom_point()
  w <- gg2d3(p, width = 900, height = 500)
  expect_s3_class(w, "gg2d3")
  expect_equal(c(w$width, w$height), c(900, 500))
  expect_null(w$x$interactivity)
  expect_equal(w$x$ir$aes_by_var, list(wt = "x", mpg = "y", `factor(cyl)` = "colour"))
  expect_equal(w$x$ir$layers[[1]]$var_names[c("x", "y")], list(x = "wt", y = "mpg"))
})

test_that("interaction options compose without replacing independent configurations", {
  w <- gg2d3(ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point())
  configured <- w |> d3_tooltip(fields = "wt", formatter = "function(d){return d.wt;}") |>
    d3_hover(opacity = 0.4, stroke = "blue", stroke_width = 2) |>
    d3_handlers(click = "console.log(d)", shiny_id = "clicked") |>
    d3_zoom(scale_extent = c(1, 16), direction = "x") |>
    d3_brush(direction = "y", fill = "red", opacity = 0.2) |>
    d3_transitions(duration = 0, easing = "linear")
  c <- configured$x$interactivity
  expect_equal(c$tooltip$fields, "wt")
  expect_equal(c$hover[c("opacity", "stroke", "stroke_width")], list(opacity = 0.4, stroke = "blue", stroke_width = 2))
  expect_equal(c$handlers$shiny_id, "clicked")
  expect_equal(c$zoom[c("scale_extent", "direction")], list(scale_extent = c(1, 16), direction = "x"))
  expect_equal(c$brush[c("direction", "fill", "opacity")], list(direction = "y", fill = "red", opacity = 0.2))
  expect_equal(c$transitions, list(enabled = FALSE, duration = 0, easing = "linear"))
})

test_that("interaction helpers reject invalid widgets and option boundaries", {
  for (helper in list(d3_tooltip, d3_hover, d3_handlers, d3_zoom, d3_brush, d3_transitions)) {
    expect_error(helper(NULL), "gg2d3 widget")
  }
  w <- gg2d3(ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point())
  for (extent in list(c(0, 2), c(3, 2), c(1, Inf), "bad", 1)) {
    expect_error(d3_zoom(w, scale_extent = extent), "scale_extent")
  }
  for (opacity in list(-0.1, 1.1, "bad")) {
    expect_error(d3_hover(w, opacity = opacity), "between 0 and 1")
    expect_error(d3_brush(w, opacity = opacity), "between 0 and 1")
  }
  expect_error(d3_zoom(w, direction = "bad"), "arg")
  expect_error(d3_brush(w, direction = "bad"), "arg")
})

test_that("SharedData supplies keys and dependencies only to linked widgets", {
  skip_if_not_installed("crosstalk")
  p <- ggplot2::ggplot(iris, ggplot2::aes(Sepal.Length, Sepal.Width, colour = Species)) + ggplot2::geom_point()
  plain <- gg2d3(p)
  keys <- paste0("row-", seq_len(nrow(iris)))
  p$data <- crosstalk::SharedData$new(iris, key = keys, group = "contracts")
  linked <- gg2d3(p)
  expect_equal(unlist(linked$x$crosstalk_key), keys)
  expect_equal(linked$x$crosstalk_group, "contracts")
  expect_true("crosstalk" %in% vapply(linked$dependencies, `[[`, "", "name"))
  expect_false("crosstalk" %in% vapply(plain$dependencies, `[[`, "", "name"))
  expect_true(length(linked$x$ir$guides) > 0)
})

test_that("sf zoom is explicitly suppressed without losing other interaction options", {
  skip_if_not_installed("sf")
  skip_if_not_installed("geojsonsf")
  sf <- sf::st_sf(label = "point", geometry = sf::st_sfc(sf::st_point(c(1, 2)), crs = 4326))
  w <- gg2d3(ggplot2::ggplot(sf) + ggplot2::geom_sf()) |> d3_tooltip() |> d3_hover() |> d3_brush()
  expect_warning(actual <- d3_zoom(w), "zoom has been suppressed")
  expect_identical(actual, w)
})
