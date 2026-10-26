skip_if_not_installed("crosstalk")

test_that("gg2d3() detects SharedData", {
  library(ggplot2)
  library(crosstalk)

  # Create SharedData
  sd <- SharedData$new(mtcars, key = ~rownames(mtcars), group = "test_group")

  # Build ggplot from SharedData - ggplot needs to store the SharedData object
  # We need to manually keep the reference for detection
  p <- ggplot(mtcars, aes(x = wt, y = mpg)) + geom_point()
  p$data <- sd  # Store SharedData object in ggplot

  # Create widget
  w <- gg2d3(p)

  # Verify crosstalk metadata is present
  expect_true(!is.null(w$x$crosstalk_key))
  expect_true(!is.null(w$x$crosstalk_group))
  expect_equal(w$x$crosstalk_group, "test_group")
})

test_that("gg2d3() works without SharedData", {
  library(ggplot2)

  # Regular ggplot with regular data frame
  p <- ggplot(mtcars, aes(x = wt, y = mpg)) + geom_point()
  w <- gg2d3(p)

  # Verify no crosstalk metadata
  expect_null(w$x$crosstalk_key)
  expect_null(w$x$crosstalk_group)
})

test_that("gg2d3() extracts correct keys", {
  library(ggplot2)
  library(crosstalk)

  # Create SharedData with explicit keys
  sd <- SharedData$new(mtcars[1:5, ], key = ~rownames(mtcars[1:5, ]))
  p <- ggplot(mtcars[1:5, ], aes(x = wt, y = mpg)) + geom_point()
  p$data <- sd
  w <- gg2d3(p)

  # Verify keys match
  expect_equal(w$x$crosstalk_key, sd$key())
  expect_equal(length(w$x$crosstalk_key), 5)
})

test_that("gg2d3() extracts correct group", {
  library(ggplot2)
  library(crosstalk)

  # Create SharedData with named group
  sd <- SharedData$new(mtcars, group = "my_group")
  p <- ggplot(mtcars, aes(x = wt, y = mpg)) + geom_point()
  p$data <- sd
  w <- gg2d3(p)

  # Verify group name matches
  expect_equal(w$x$crosstalk_group, sd$groupName())
  expect_equal(w$x$crosstalk_group, "my_group")
})

test_that("Crosstalk dependencies attached", {
  library(ggplot2)
  library(crosstalk)

  sd <- SharedData$new(mtcars)
  p <- ggplot(mtcars, aes(x = wt, y = mpg)) + geom_point()
  p$data <- sd
  w <- gg2d3(p)

  # Verify crosstalk dependencies are included
  expect_true(!is.null(w$dependencies))
  dep_names <- sapply(w$dependencies, function(d) d$name)
  expect_true("crosstalk" %in% dep_names)
})

test_that("brush selections publish crosstalk keys", {
  brush_js <- paste(
    readLines(system.file("htmlwidgets/modules/brush.js", package = "gg2d3"), warn = FALSE),
    collapse = "\n"
  )

  expect_match(brush_js, "syncCrosstalkSelection\\(containerEl, panelGroup, pixelRect\\)")
  expect_match(brush_js, "collectSelectedCrosstalkKeys")
  expect_match(brush_js, "window\\.gg2d3\\.crosstalk\\.selectByKeys\\(containerEl, selectedKeys\\)")
  expect_match(brush_js, "clearCrosstalkSelection\\(containerEl\\)")
})

test_that("renderer binds Crosstalk keys and checks transport availability", {
  ctx <- audit_js_context("scales.js")
  binding <- paste(readLines(system.file("htmlwidgets/gg2d3.js", package = "gg2d3")), collapse = "\n")
  binding <- sub("function draw(ir, elW, elH) {", "function draw(ir, elW, elH) { return;", binding, fixed = TRUE)
  ctx$eval("var definition, bound=[], initialized=0, available=false;
    var HTMLWidgets={widget:function(d){definition=d;}};
    window.gg2d3.crosstalk={bind:function(el,keys,group){bound.push({keys:keys,group:group});},
      isAvailable:function(){return available;},init:function(){initialized++;},initShinyHandlers:function(){}};")
  ctx$eval(binding)
  ctx$eval("var widget=definition.factory({},640,400),payload={ir:{scales:{},layers:[]},crosstalk_key:['a','b'],crosstalk_group:'linked'};
    widget.renderValue(payload);widget.resize(800,500);")
  expect_equal(ctx$get("bound.length"), 2)
  expect_equal(ctx$get("bound[1].keys"), c("a", "b"))
  expect_equal(ctx$get("bound[1].group"), "linked")
  expect_equal(ctx$get("initialized"), 0)
  ctx$eval("available=true;widget.renderValue(payload);")
  expect_equal(ctx$get("initialized"), 1)
})

test_that("Regular plots have no crosstalk dependencies", {
  library(ggplot2)

  p <- ggplot(mtcars, aes(x = wt, y = mpg)) + geom_point()
  w <- gg2d3(p)

  dep_names <- vapply(w$dependencies, function(d) d$name, character(1))
  expect_false("crosstalk" %in% dep_names)
})

test_that("SharedData detection handles missing crosstalk package gracefully", {
  library(ggplot2)

  # Regular data frame (no SharedData)
  p <- ggplot(mtcars, aes(x = wt, y = mpg)) + geom_point()

  # Should not error even if checking for crosstalk
  expect_no_error({
    w <- gg2d3(p)
  })
})

test_that("legend-enabled widget keeps crosstalk metadata and dependency", {
  library(ggplot2)
  library(crosstalk)

  sd <- SharedData$new(iris, key = ~row.names(iris), group = "legend_group")
  p <- ggplot(iris, aes(Sepal.Length, Sepal.Width, colour = Species)) +
    geom_point()
  p$data <- sd

  w <- gg2d3(p)

  expect_equal(w$x$crosstalk_group, "legend_group")
  expect_equal(length(w$x$crosstalk_key), nrow(iris))
  expect_true(length(w$x$ir$guides) >= 1)
  expect_equal(w$x$ir$guides[[1]]$type, "legend")

  dep_names <- sapply(w$dependencies, function(d) d$name)
  expect_true("crosstalk" %in% dep_names)
})

test_that("continuous colorbar with SharedData remains crosstalk-compatible", {
  library(ggplot2)
  library(crosstalk)

  sd <- SharedData$new(iris, key = ~row.names(iris), group = "colorbar_group")
  p <- ggplot(iris, aes(Sepal.Length, Sepal.Width, colour = Petal.Length)) +
    geom_point()
  p$data <- sd

  w <- gg2d3(p)

  expect_equal(w$x$crosstalk_group, "colorbar_group")
  expect_equal(length(w$x$crosstalk_key), nrow(iris))
  expect_equal(w$x$ir$guides[[1]]$type, "colorbar")

  dep_names <- sapply(w$dependencies, function(d) d$name)
  expect_true("crosstalk" %in% dep_names)
})

test_that("crosstalk compatibility: merged legends with shared data", {
  library(ggplot2)
  library(crosstalk)

  sd <- SharedData$new(iris, group = "merged_group")
  p <- ggplot(iris, aes(Sepal.Length, Sepal.Width, colour = Species, shape = Species)) +
    geom_point()
  p$data <- sd

  w <- gg2d3(p)

  expect_equal(w$x$crosstalk_group, "merged_group")
  expect_equal(length(w$x$ir$guides), 1)
  guide <- w$x$ir$guides[[1]]
  expect_true("colour" %in% unlist(guide$aesthetics))
  expect_true("shape" %in% unlist(guide$aesthetics))

  # Verify keys have both aesthetic values and labels
  expect_true(all(sapply(guide$keys, function(k) all(c("colour", "shape", "label", "value") %in% names(k)))))
})
