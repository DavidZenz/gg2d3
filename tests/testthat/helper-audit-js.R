# Execute shipped JavaScript with the vendored D3; no network or npm runtime.
audit_js_context <- function(modules = character()) {
  testthat::skip_if_not_installed("V8")
  ctx <- V8::v8()
  ctx$eval("var window = {gg2d3:{}}; var console = {warn:function(){},error:function(){},log:function(){}};")
  root <- system.file("htmlwidgets", package = "gg2d3")
  ctx$source(file.path(root, "lib", "d3", "d3.v7.min.js"))
  for (module in modules) ctx$source(file.path(root, "modules", module))
  ctx
}

audit_js_value <- function(ctx, expression) {
  ctx$eval(paste0("var auditResult = (", expression, ");"))
  ctx$get("auditResult")
}
