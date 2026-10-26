test_that("categorical positions and domains use each panel's trained scales", {
  df <- data.frame(f = c("A", "A", "B", "B", "B"),
                   x = c("apple", "banana", "cherry", "date", "elderberry"), y = 1:5)
  for (facet in list(ggplot2::facet_wrap(~f, scales = "free_x"), ggplot2::facet_grid(~f, scales = "free_x"))) {
    p <- ggplot2::ggplot(df, ggplot2::aes(x, y)) + ggplot2::geom_point() + facet
    ir <- as_d3_ir(p)
    expect_equal(vapply(ir$layers[[1]]$data, `[[`, character(1), "x"), df$x)
    expect_equal(ir$panels[[1]]$x_scale$domain, c("apple", "banana"))
    expect_equal(ir$panels[[2]]$x_scale$domain, c("cherry", "date", "elderberry"))
    expect_equal(ir$panels[[2]]$x_scale$labels, c("cherry", "date", "elderberry"))
  }
  p <- ggplot2::ggplot(df, ggplot2::aes(y, x)) + ggplot2::geom_point() + ggplot2::facet_wrap(~f, scales = "free_y")
  expect_equal(as_d3_ir(p)$panels[[2]]$y_scale$domain, c("cherry", "date", "elderberry"))
})

test_that("guides merge only for compatible variables and keys", {
  df <- data.frame(x = 1:3, y = 1:3, a = c("A", "B", "C"), b = c("X", "Y", "Z"))
  p <- ggplot2::ggplot(df, ggplot2::aes(x, y, colour = a, shape = b)) +
    ggplot2::geom_point() + ggplot2::labs(colour = "Group", shape = "Group")
  expect_length(as_d3_ir(p)$guides, 2)
  # Even matching levels and titles cannot merge different source variables.
  df$b <- df$a
  p$data <- df
  expect_length(as_d3_ir(p)$guides, 2)
  p <- ggplot2::ggplot(df, ggplot2::aes(x, y, colour = a, shape = a)) + ggplot2::geom_point()
  ir <- as_d3_ir(p)
  expect_length(ir$guides, 1)
  expect_setequal(unlist(ir$guides[[1]]$aesthetics), c("colour", "shape"))
  colour <- ir$guides[[1]]; colour$aesthetics <- list("colour")
  shape <- colour; shape$aesthetics <- list("shape"); shape$keys <- rev(shape$keys)
  for (i in seq_along(shape$keys)) {
    shape$keys[[i]]$colour <- NULL
    shape$keys[[i]]$shape <- paste0("shape-", shape$keys[[i]]$value)
    colour$keys[[i]]$shape <- NULL
  }
  merged <- gg2d3_ir_merge_guides(list(colour, shape))
  expect_equal(vapply(merged[[1]]$keys, `[[`, character(1), "shape"), c("shape-A", "shape-B", "shape-C"))
  shape$type <- "colorbar"
  expect_length(gg2d3_ir_merge_guides(list(colour, shape)), 2)
})
