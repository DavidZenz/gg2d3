test_that("default tooltip content and formatter error fallbacks escape HTML", {
  ctx <- audit_js_context(c("public-data.js", "tooltip.js"))
  ctx$assign("row", setNames(list('<img src=x onerror=alert(1)> & "quoted"'), "<field>"))
  html <- ctx$eval("window.gg2d3.tooltip.format(row,{}, {})")
  expect_match(html, "&lt;field&gt;", fixed = TRUE)
  expect_match(html, "&lt;img", fixed = TRUE)
  expect_match(html, "&amp; &quot;quoted&quot;", fixed = TRUE)
  expect_false(grepl("<img", html, fixed = TRUE))
  ctx$assign("config", list(formatter = "function(field,value){throw new Error('bad');}"))
  expect_equal(ctx$eval("window.gg2d3.tooltip.format(row,config,{})"), html)
  ctx$assign("config", list(formatter = "function(d){throw new Error('bad');}"))
  expect_equal(ctx$eval("window.gg2d3.tooltip.format(row,config,{})"), html)
})

test_that("formatter APIs run and compile only once for a configuration", {
  ctx <- audit_js_context("tooltip.js")
  ctx$eval("var NativeFunction=Function, compilations=0;
    Function=function(){compilations++;return NativeFunction.apply(null,arguments);};
    var config={formatter:'function(field,value){return field+\": \"+value.toFixed(1);}'};
    var format=window.gg2d3.tooltip.format;")
  expect_match(ctx$eval("format({x:1},config,{})"), "x: 1.0", fixed = TRUE)
  ctx$eval("format({x:2},config,{})")
  expect_equal(ctx$get("compilations"), 1)
  expect_match(ctx$eval("format({x:1},{fields:'x'},{})"), "<strong>x:</strong>", fixed = TRUE)
  expect_equal(ctx$eval("format({x:2},{formatter:'function(d){return \"<b>\"+d.x+\"</b>\";}'},{})"), "<b>2</b>")
  expect_equal(ctx$eval("format({x:3},{formatter:'return String(d.x);'},{})"), "3")
  expect_match(ctx$eval("format({x:4},{formatter:'(field, value) => field + value'},{})"), "x4", fixed = TRUE)
})

test_that("shared sanitization preserves public data and excludes private tooltip fields", {
  ctx <- audit_js_context(c("public-data.js", "tooltip.js"))
  private_fields <- c("_polygonPoints", "_sourceIndex", "_geom", "_centroid",
                      "_sfFamily", "_sfAnchor", "_pointCoord", "_pointIndex")
  public <- list(x = 2, label = "public", row_id = "row-1")
  ctx$assign("row", c(public, setNames(as.list(seq_along(private_fields)), private_fields)))
  ctx$assign("privateFields", private_fields)
  expect_equal(audit_js_value(ctx, "window.gg2d3.publicData.sanitizeDatum(row)"), public)
  expect_equal(audit_js_value(ctx, "window.gg2d3.tooltip.format(row, {fields:privateFields}, {})"), "")
  expect_true(audit_js_value(ctx,
    "window.gg2d3.tooltip.format(row, {}, {}) === window.gg2d3.tooltip.format(window.gg2d3.publicData.sanitizeDatum(row), {}, {})"))
})
