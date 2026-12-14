phase61_polygon_donut_plot <- function() {
  polygon_data <- data.frame(
    shape = rep("donut", 10L),
    subgroup = rep(c("outer", "inner"), each = 5L),
    x = c(0, 4, 4, 0, 0, 1, 1, 3, 3, 1),
    y = c(0, 0, 4, 4, 0, 1, 3, 3, 1, 1)
  )

  ggplot2::ggplot(
    polygon_data,
    ggplot2::aes(x = x, y = y, group = shape, subgroup = subgroup)
  ) +
    ggplot2::geom_polygon(
      fill = "#79A7D3",
      colour = "#1B365D",
      linewidth = 1,
      rule = "evenodd"
    ) +
    ggplot2::coord_fixed() +
    ggplot2::theme_void()
}
