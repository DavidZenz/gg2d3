test_that("IR v1 accepts valid log ranges on both sides of transformed zero", {
  for (x in list(c(0.01, 0.1, 1), c(1, 10, 100), c(10, 100, 1000))) {
    p <- ggplot2::ggplot(data.frame(x = x, y = 1:3), ggplot2::aes(x, y)) +
      ggplot2::geom_point() + ggplot2::scale_x_log10()
    ir <- as_d3_ir(p)
    expect_equal(ir$ir_version, 1L)
    expect_identical(ir$scales$x$position_space, "built")
    expect_equal(vapply(ir$layers[[1]]$data, `[[`, numeric(1), "x"), log10(x))
    expect_silent(validate_ir(ir))
  }
})

test_that("built scale positions, inverses and labels use a consistent space", {
  ctx <- audit_js_context("scales.js")
  ctx$eval("var scales=window.gg2d3.scales;")
  transforms <- list(
    list(transform = "log10", domain = c(-2, 2), x = 0, original = 1),
    list(transform = "log2", domain = c(-2, 2), x = 0, original = 1),
    list(transform = "sqrt", domain = c(1, 3), x = 2, original = 4),
    list(transform = "reverse", domain = c(-3, -1), x = -2, original = 2),
    list(transform = "symlog", domain = c(-2, 2), x = 0, original = 0, sigma = 2, base = 10)
  )
  for (desc in transforms) {
    ctx$assign("desc", c(list(type = "continuous", position_space = "built"), desc))
    expect_equal(audit_js_value(ctx, "scales.createScale(desc,[0,100])(desc.x)"), 50)
    expect_equal(audit_js_value(ctx, "scales.toDataValue(desc,desc.x)"), desc$original)
  }
  ctx$eval("desc={type:'continuous',position_space:'built',transform:'symlog',sigma:2,base:10,domain:[0,2]};")
  expect_equal(audit_js_value(ctx, "scales.toDataValue(desc,1)"), 4 * sinh(log(10)))
  ctx$eval("var desc={type:'continuous',position_space:'built',transform:'log10',domain:[-2,2],labels:['0.01','1','100']};
    var axis=d3.axisBottom(scales.createScale(desc,[0,100]));scales.applyAxisFormat(axis,[-2,0,2],desc);")
  expect_equal(audit_js_value(ctx, "axis.tickFormat()(0)"), "1")
  expect_equal(audit_js_value(ctx, "scales.formatValue(desc,1)"), "10")
  expect_false(audit_js_value(ctx, "scales.canInvert({position_space:'built',transform:'custom'})"))
  expect_null(audit_js_value(ctx, "scales.toDataValue({position_space:'built',transform:'custom'},1)"))
  # Legacy data-space IR keeps its original nonlinear interpretation.
  expect_equal(audit_js_value(ctx, "scales.createScale({type:'continuous',transform:'log10',domain:[1,100]},[0,100])(10)"), 50)
})

test_that("pseudo log parameters and tick labels are retained from R", {
  p <- ggplot2::ggplot(data.frame(x = c(-10, 0, 10), y = 1:3), ggplot2::aes(x, y)) +
    ggplot2::geom_point() + ggplot2::scale_x_continuous(trans = scales::pseudo_log_trans(sigma = 2, base = 10))
  ir <- as_d3_ir(p)
  expect_equal(ir$scales$x$sigma, 2)
  expect_equal(ir$scales$x$base, 10)
  expect_equal(length(ir$scales$x$breaks), length(ir$scales$x$labels))
})

test_that("brush inversion uses original units and physical directions after flip", {
  ctx <- audit_js_context(c("scales.js", "brush.js"))
  source <- paste(readLines(system.file("htmlwidgets/modules/brush.js", package = "gg2d3")), collapse = "\n")
  source <- sub("attach: attach", "attach: attach, invertSelection: invertSelection", source, fixed = TRUE)
  ctx$eval(source)
  ctx$eval("var xd={type:'continuous',position_space:'built',transform:'log10',domain:[-2,2]},
      yd={type:'continuous',position_space:'built',transform:'reverse',domain:[-10,0]};
    var rect={px0:25,px1:75,py0:25,py1:75};
    var invert=window.gg2d3.brush.invertSelection,make=window.gg2d3.scales.createScale;
    var bounds=invert(rect,make(xd,[0,100]),make(yd,[100,0]),xd,yd,'xy',false);")
  expect_equal(ctx$get("bounds.xmin"), 0.1)
  expect_equal(ctx$get("bounds.xmax"), 10)
  expect_equal(ctx$get("bounds.ymin"), 2.5)
  expect_equal(ctx$get("bounds.ymax"), 7.5)
  ctx$eval("bounds=invert(rect,make(xd,[100,0]),make(yd,[0,100]),xd,yd,'x',true);")
  expect_null(ctx$get("bounds.xmin"))
  expect_equal(ctx$get("bounds.ymin"), 2.5)
  expect_equal(ctx$get("bounds.ymax"), 7.5)
  ctx$eval("var cd={type:'categorical',domain:['a','b']}; bounds=invert({px0:0,px1:100},make(cd,[0,100]),make(yd,[0,100]),cd,yd,'x',false);")
  expect_equal(ctx$get("bounds.xCategories"), c("a", "b"))
})

test_that("direct IR is validated and the legacy bridge leaves validation unchanged", {
  legacy <- list(scales = list(x = list(type = "continuous", domain = c(1, 10), transform = "log10"),
                              y = list(type = "continuous", domain = c(0, 1))), layers = list())
  expect_identical(validate_ir(legacy), legacy)
  .gg2d3_legacy_notice$warned <- FALSE
  on.exit({.gg2d3_legacy_notice$warned <- FALSE}, add = TRUE)
  expect_warning(w <- gg2d3(legacy), "Unversioned transformed IR")
  expect_silent(gg2d3(legacy))
  expect_equal(w$x$ir$scales$x$position_space, "data")
  expect_null(legacy$scales$x$position_space)
  expect_error(gg2d3(list(scales = list(), layers = list())), "x.*scale")
  ir <- as_d3_ir(ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point())
  future <- ir; future$ir_version <- 99
  expect_error(gg2d3(future), "Unsupported IR version")
  bad <- ir; bad$scales$x$domain <- c(NA, 1)
  expect_error(gg2d3(bad), "finite")
  bad <- ir; bad$layers[[1]]$data[[1]]$PANEL <- 99L
  expect_error(gg2d3(bad), "unknown PANEL")
  bad <- ir; bad$panels[[2]] <- bad$panels[[1]]
  expect_error(gg2d3(bad), "unique")
  ir$layers[[1]]$data <- list()
  expect_silent(gg2d3(ir))
  ir$scales$x$domain <- c(low = 0, high = 1)
  expect_identical(validate_ir(ir), ir)
  expect_null(names(gg2d3(ir)$x$ir$scales$x$domain))
})

test_that("scalar JSON descriptors retain singleton categorical and tick values", {
  ctx <- audit_js_context("scales.js")
  ctx$eval("var s=window.gg2d3.scales,desc={type:'categorical',position_space:'built',domain:'A',breaks:'A',labels:'Only A'};
    var scale=s.createScale(desc,[0,100]),axis=d3.axisBottom(scale);s.applyAxisFormat(axis,'A',desc);")
  expect_equal(ctx$get("scale.domain()"), "A")
  expect_true(audit_js_value(ctx, "Number.isFinite(scale('A'))"))
  expect_equal(ctx$get("axis.tickValues()"), "A")
  expect_equal(audit_js_value(ctx, "axis.tickFormat()('A')"), "Only A")
})
