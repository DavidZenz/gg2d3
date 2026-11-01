# Legacy normalization is deliberately separate from the non-mutating validator.
.gg2d3_legacy_notice <- new.env(parent = emptyenv())

normalize_ir <- function(ir) {
  validate_ir(ir)
  legacy <- is.null(ir$ir_version)
  transformed <- legacy && any(vapply(ir$scales[c("x", "y")], function(scale) {
    !is.null(scale$transform) && !scale$transform %in% c("identity", "date", "time", "datetime")
  }, logical(1)))
  if (transformed && !isTRUE(.gg2d3_legacy_notice$warned)) {
    .gg2d3_legacy_notice$warned <- TRUE
    warning("Unversioned transformed IR retains legacy scale semantics; regenerate with as_d3_ir() for corrected built-space scales.", call. = FALSE)
  }
  normalize_scale <- function(scale) {
    for (key in c("domain", "continuous_range", "breaks", "minor_breaks", "labels", "base", "sigma")) {
      if (!is.null(scale[[key]])) scale[[key]] <- unname(scale[[key]])
    }
    scale
  }
  for (axis in c("x", "y")) {
    if (legacy && is.null(ir$scales[[axis]]$position_space)) ir$scales[[axis]]$position_space <- "data"
    ir$scales[[axis]] <- normalize_scale(ir$scales[[axis]])
  }
  for (i in seq_along(ir$panels)) for (axis in c("x", "y")) {
    key <- paste0(axis, "_scale")
    if (!is.null(ir$panels[[i]][[key]])) ir$panels[[i]][[key]] <- normalize_scale(ir$panels[[i]][[key]])
    for (field in c("range", "breaks", "minor_breaks", "labels")) {
      key <- paste0(axis, "_", field)
      if (!is.null(ir$panels[[i]][[key]])) ir$panels[[i]][[key]] <- unname(ir$panels[[i]][[key]])
    }
  }
  ir
}
