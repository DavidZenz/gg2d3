test_that("zoom updates closed polygon subpaths without touching mark metadata", {
  ctx <- audit_js_context(c("constants.js", "geom-registry.js"))
  ctx$assign("vertices", phase61_polygon_donut_plot()$data, dataframe = "rows")
  ctx$eval("function zoom(points, flip) {
    var datum = {_polygonPoints: points}, attrs = {};
    var panel = {selectAll(selector) {
      return {transition() {return this;}, each() {return this;},
        attr(name, fn) {
          if (selector === 'path.geom-polygon') attrs[name] = fn(datum);
          return this;
        }};
    }};
    window.gg2d3.geomRegistry.updateGeoms(panel, x => x*2, y => y*3, {transition:{}, flip});
    return attrs;
  }
  var outer = vertices.slice(0,5), rings = [outer, vertices.slice(5)];")
  expect_equal(audit_js_value(ctx, "zoom(outer, false).d"), "M0,0L8,0L8,12L0,12L0,0Z")
  expect_equal(audit_js_value(ctx, "zoom(rings, false).d"),
               "M0,0L8,0L8,12L0,12L0,0ZM2,3L2,9L6,9L6,3L2,3Z")
  expect_equal(audit_js_value(ctx, "zoom(rings, true).d"),
               "M0,0L0,8L12,8L12,0L0,0ZM3,2L9,2L9,6L3,6L3,2Z")
  expect_equal(audit_js_value(ctx, "Object.keys(zoom(rings, false))"), "d")
})
