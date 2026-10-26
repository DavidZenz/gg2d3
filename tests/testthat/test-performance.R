# Correctness at a representative payload size; timing belongs in benchmarks.
test_that("IR conversion preserves 5000 point rows and mapped values", {
  df <- data.frame(x = seq_len(5000), y = seq_len(5000) / 10,
                   group = rep(letters[1:5], length.out = 5000))
  p <- ggplot2::ggplot(df, ggplot2::aes(x, y, colour = group)) + ggplot2::geom_point(alpha = 0.5)
  ir <- as_d3_ir(p)
  expect_length(ir$layers[[1]]$data, 5000)
  expect_equal(vapply(ir$layers[[1]]$data, `[[`, numeric(1), "x"), df$x)
  expect_equal(vapply(ir$layers[[1]]$data, `[[`, numeric(1), "y"), df$y)
})

# Actual changed-payload behavior is tested in test-audit-lifecycle.R and
# test-audit-browser.R. Identical JSON is not evidence of a JavaScript update.
