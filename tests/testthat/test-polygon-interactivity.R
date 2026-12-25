test_that("a compound polygon exposes only the representative row to callbacks", {
  ctx <- audit_js_context(c("constants.js", "scales.js", "public-data.js",
                            "geom-registry.js", "geoms/polygon.js"))
  ctx$assign("layer", as_d3_ir(phase61_polygon_donut_plot())$layers[[1]], auto_unbox = TRUE)
  ctx$eval("var row, group = {append() {return this;}, attr() {return this;},
            datum(d) {row = d; return this;}};
    window.gg2d3.geomRegistry.render(layer, group, x => x, y => y, {});
    var data = window.gg2d3.publicData;")
  expect_true(audit_js_value(ctx, "Array.isArray(row._polygonPoints[0])"))
  expect_equal(audit_js_value(ctx, "row._sourceIndex"), 0)
  expect_equal(audit_js_value(ctx, "data.sanitizeDatum(row)"), audit_js_value(ctx, "layer.data[0]"))
  expect_false(audit_js_value(ctx, "data.publicFieldNames(row).some(k => k.startsWith('_'))"))
})
