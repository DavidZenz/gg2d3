library(ggplot2)

test_that("GEOM-01 ordinary labels declare bounded box IR and renderer support", {
  plot <- ggplot(
    data.frame(x = 1, y = 2, label = "A"),
    aes(x, y, label = label)
  ) +
    do.call(geom_label, c(list(
      fill = "white",
      colour = "black",
      alpha = 0.7,
      size = 4,
      label.padding = grid::unit(0.2, "lines"),
      hjust = 0,
      vjust = 1,
      angle = 30,
      family = "serif"
    ), if (utils::packageVersion("ggplot2") < "4.0.0") list(label.size = 0.4) else list(linewidth = 0.4)))

  ir <- as_d3_ir(plot)
  layer <- ir$layers[[1]]
  row <- layer$data[[1]]

  expect_equal(layer$geom, "label")
  expect_equal(row$label, "A")
  expect_equal(row$fill, "white")
  expect_equal(row$colour, "black")
  expect_equal(row$alpha, 0.7)
  expect_equal(row$size, 4)
  expect_equal(row$linewidth, 0.4)
  expect_equal(row$hjust, 0)
  expect_equal(row$vjust, 1)
  expect_equal(row$angle, 30)
  expect_equal(row$family, "serif")
  expect_true(is.list(layer$params$label))
  expect_true(is.numeric(layer$params$label$padding))
  expect_gt(layer$params$label$padding, 0)
  expect_no_warning(validate_ir(ir))

})
