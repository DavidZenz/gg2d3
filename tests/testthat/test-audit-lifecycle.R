test_that("interaction helpers configure the payload without redundant onRender hooks", {
  p <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point()
  w <- gg2d3(p, width = 900, height = 500) |>
    d3_tooltip() |> d3_hover() |> d3_handlers(click = "console.log(d)") |>
    d3_zoom() |> d3_brush() |> d3_transitions(duration = 0)
  expect_null(w$jsHooks$render)
  expect_equal(w$width, 900)
  expect_equal(w$height, 500)
  expect_equal(sort(names(w$x$interactivity)), sort(c("tooltip", "hover", "handlers", "zoom", "brush", "transitions")))
})
