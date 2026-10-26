library(ggplot2)

test_that("Cartesian geom families preserve required fields and built numeric values", {
  df <- data.frame(x = c(3, 1, 2), y = c(2, 4, 3), label = c("a", "b", "c"))
  p <- ggplot(df, aes(x, y))
  cases <- list(
    point = list(p + geom_point(), "point", c("x", "y", "shape", "size")),
    line = list(p + geom_line(), "line", c("x", "y", "group")),
    path = list(p + geom_path(), "path", c("x", "y", "group")),
    bar = list(p + geom_col(), "bar", c("xmin", "xmax", "ymin", "ymax")),
    text = list(p + geom_text(aes(label = label)), "text", c("x", "y", "label")),
    area = list(p + geom_area(), "area", c("x", "ymin", "ymax")),
    ribbon = list(p + geom_ribbon(aes(ymin = y - 1, ymax = y + 1)), "ribbon", c("x", "ymin", "ymax")),
    segment = list(p + geom_segment(aes(xend = x + 1, yend = y + 1)), "segment", c("x", "y", "xend", "yend")),
    hline = list(ggplot() + geom_hline(yintercept = c(2, 4)), "hline", "yintercept"),
    vline = list(ggplot() + geom_vline(xintercept = c(1, 3)), "vline", "xintercept"),
    abline = list(ggplot() + geom_abline(slope = c(1, 2), intercept = c(0, 1)), "abline", c("slope", "intercept")),
    rug = list(p + geom_rug(), "rug", c("x", "y")),
    errorbar = list(p + geom_errorbar(aes(ymin = y - 1, ymax = y + 1)), "errorbar", c("x", "ymin", "ymax")),
    linerange = list(p + geom_linerange(aes(ymin = y - 1, ymax = y + 1)), "linerange", c("x", "ymin", "ymax")),
    pointrange = list(p + geom_pointrange(aes(ymin = y - 1, ymax = y + 1)), "pointrange", c("x", "y", "ymin", "ymax"))
  )
  for (name in names(cases)) {
    case <- cases[[name]]
    expect_layer_contract(case[[1]], case[[2]], case[[3]], name)
  }
})

test_that("statistical geom families retain computed fields instead of recomputing statistics", {
  p <- ggplot(mtcars, aes(wt, mpg))
  cases <- list(
    boxplot = list(ggplot(mtcars, aes(factor(cyl), mpg)) + geom_boxplot(notch = TRUE), "boxplot", c("lower", "middle", "upper", "ymin", "ymax", "outliers", "notchlower", "notchupper")),
    violin = list(ggplot(mtcars, aes(factor(cyl), mpg)) + geom_violin(), "violin", c("y", "violinwidth")),
    density = list(ggplot(mtcars, aes(mpg, fill = factor(cyl))) + geom_density(), "density", c("x", "y", "group")),
    smooth = list(p + geom_smooth(method = "lm", se = TRUE), "smooth", c("x", "y", "ymin", "ymax")),
    smooth_no_se = list(p + geom_smooth(method = "lm", se = FALSE), "smooth", c("x", "y")),
    histogram = list(ggplot(mtcars, aes(mpg)) + geom_histogram(bins = 5), "bar", c("xmin", "xmax", "ymin", "ymax")),
    dotplot = list(ggplot(mtcars, aes(mpg)) + geom_dotplot(binwidth = 2), "dotplot", c("x", "count"))
  )
  for (name in names(cases)) {
    case <- cases[[name]]
    expect_layer_contract(case[[1]], case[[2]], case[[3]], name)
  }
})
