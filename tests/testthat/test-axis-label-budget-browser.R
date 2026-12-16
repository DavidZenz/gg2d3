test_that("long categorical left ticks leave horizontal bars visible after resize", {
  skip_browser_visual_smoke()
  long <- paste(rep("Long product description", 8), collapse = " ")
  df <- data.frame(product = factor(c("Short label", long), levels = c("Short label", long)),
                   value = c(1, 2), group = c("Alpha", "Beta"))
  plot <- ggplot2::ggplot(df, ggplot2::aes(product, value, fill = group)) +
    ggplot2::geom_col() + ggplot2::coord_flip() + ggplot2::theme_minimal()
  b <- browser_contract(gg2d3(plot, width = 400, height = 300), "axis-label-budget")
  on.exit(b$session$close(), add = TRUE)
  full <- as.character(jsonlite::toJSON(long, auto_unbox = TRUE))
  # saveWidget() measures the outer container, not the widget's styled width.
  b$js("document.querySelector('#htmlwidget_container').style.width = '100vw';
        document.querySelector('.html-widget').style.width = '100%';")
  results <- lapply(c(400, 768, 320, 400), function(width) {
    b$session$Emulation$setDeviceMetricsOverride(
      width = as.integer(width), height = 700L, deviceScaleFactor = 1, mobile = FALSE
    )
    b$js(sprintf("new Promise((resolve, reject) => {
      const expected = %s;
      const deadline = performance.now() + 3000;
      function waitForWidth() {
        const node = document.querySelector('.html-widget svg');
        const actual = node?.getBoundingClientRect().width;
        if (actual === expected) resolve(actual);
        else if (performance.now() >= deadline) {
          reject(new Error('Expected SVG width ' + expected + ', got ' + actual));
        } else requestAnimationFrame(waitForWidth);
      }
      waitForWidth();
    })", width))
    z <- b$js(sprintf("(() => {
      const full = %s;
      const svg = document.querySelector('.html-widget svg');
      const frame = svg.getBoundingClientRect();
      const legend = svg.querySelector('.gg2d3-legend').getBoundingClientRect();
      const bars = Array.from(svg.querySelectorAll('rect.geom-bar'));
      const ticks = Array.from(svg.querySelectorAll('.axis-left .tick'));
      const tick = ticks.find(t => t.__data__ === full);
      const label = tick.querySelector('text');
      return { width: frame.width, barCount: bars.length,
        barsContained: bars.every(n => {
          const r = n.getBoundingClientRect();
          return r.width > 0 && r.left >= frame.left - 1 &&
            r.right <= frame.right + 1 && r.right < legend.left;
        }),
        labelContained: label.getBoundingClientRect().left >= frame.left - 1,
        full: label.getAttribute('aria-label'),
        title: tick.querySelector('title')?.textContent,
        visible: label.textContent,
        short: ticks.find(t => t.__data__ === 'Short label').querySelector('text').textContent };
    })()", full))
    expect_equal(z$width, width)
    expect_equal(z$barCount, 2)
    expect_true(z$barsContained)
    expect_true(z$labelContained)
    expect_identical(z$full, long)
    expect_identical(z$title, long)
    expect_true(endsWith(z$visible, "\u2026"))
    expect_identical(z$short, "Short label")
    z
  })
  expect_gt(nchar(results[[2]]$visible), nchar(results[[3]]$visible))
  expect_identical(results[[1]]$visible, results[[4]]$visible)
  finish_browser_contract(b, results)
})
