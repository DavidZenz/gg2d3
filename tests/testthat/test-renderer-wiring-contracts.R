test_that("the shipped manifest loads modules and registers every contracted geom alias", {
  root <- system.file("htmlwidgets", package = "gg2d3")
  manifest <- readLines(file.path(root, "gg2d3.yaml"), warn = FALSE)
  # Read the shipping manifest only; execute JavaScript instead of matching source text.
  scripts <- trimws(sub("^[[:space:]]*-[[:space:]]*", "", manifest[grepl("^[[:space:]]+- .*js$", manifest)]))
  ctx <- audit_js_context()
  for (script in scripts) ctx$source(file.path(root, "modules", script))
  expect_length(audit_js_value(ctx,
    "window.gg2d3.geomContracts.all().flatMap(function(entry){return entry.aliases.length ? entry.aliases : [entry.geom];}).filter(function(name){return !window.gg2d3.geomRegistry.has(name);})"), 0)
  expect_true(audit_js_value(ctx, "window.gg2d3.geomContracts.selectorsFor('events').length > 0"))
})
