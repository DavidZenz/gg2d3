polygon_context <- function() {
  ctx <- audit_js_context(c("constants.js", "scales.js", "geom-registry.js", "geoms/polygon.js"))
  layer <- as_d3_ir(phase61_polygon_donut_plot())$layers[[1]]
  ctx$assign("layer", layer, auto_unbox = TRUE)
  ctx$eval("var registry = window.gg2d3.geomRegistry;
    function render(flip) {
      var marks = [];
      var group = {append(tag) {
        var mark = {tag, datum(d) {this.row = d; return this;},
                    attr(k,v) {this[k] = v; return this;}};
        marks.push(mark);
        return mark;
      }};
      registry.render(layer, group, x => x, y => y, {flip});
      return marks;
    }")
  ctx
}

test_that("a compound polygon is one styled mark with two independent closed rings", {
  ctx <- polygon_context()
  ctx$eval("layer.data[0]._sourceIndex = 17; var marks = render(false), mark = marks[0];")
  expect_equal(audit_js_value(ctx, "marks.length"), 1)
  expect_equal(audit_js_value(ctx, "mark.d"), "M0,0L4,0L4,4L0,4L0,0ZM1,1L1,3L3,3L3,1L1,1Z")
  expect_equal(audit_js_value(ctx, "mark['fill-rule']"), "evenodd")
  expect_equal(audit_js_value(ctx, "mark.fill"), "#79A7D3")
  expect_equal(audit_js_value(ctx, "mark.stroke"), "#1B365D")
  expect_equal(audit_js_value(ctx, "mark.row._sourceIndex"), 17)
  expect_equal(audit_js_value(ctx, "mark.row._polygonPoints.map(r => r.length)"), c(5, 5))
  ctx$eval("layer.params.rule = 'winding'; var flipped = render(true)[0];")
  expect_equal(audit_js_value(ctx, "flipped['fill-rule']"), "nonzero")
  expect_equal(audit_js_value(ctx, "flipped.d"), "M0,0L0,4L4,4L4,0L0,0ZM1,1L3,1L3,3L1,3L1,1Z")
})

test_that("legacy polygons keep a flat datum and the first finite source row", {
  ctx <- polygon_context()
  ctx$eval("layer.data = layer.data.slice(0,5); layer.data.forEach(r => delete r.subgroup);
            delete layer.params.rule; layer.data[0].x = NaN; var mark = render(false)[0];")
  expect_equal(audit_js_value(ctx, "mark.row._sourceIndex"), 1)
  expect_equal(audit_js_value(ctx, "mark.row._polygonPoints.map(p => p.x)"), c(4,4,0,0))
  expect_equal(audit_js_value(ctx, "mark.d"), "M4,0L4,4L0,4L0,0Z")
})
