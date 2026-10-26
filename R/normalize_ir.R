# Legacy normalization is deliberately separate from the non-mutating validator.
.gg2d3_legacy_notice <- new.env(parent = emptyenv())

normalize_ir <- function(ir) {
  validate_ir(ir)
  if (!is.null(ir$ir_version)) return(ir)
  transformed <- any(vapply(ir$scales[c("x", "y")], function(scale) {
    !is.null(scale$transform) && !scale$transform %in% c("identity", "date", "time", "datetime")
  }, logical(1)))
  if (transformed && !isTRUE(.gg2d3_legacy_notice$warned)) {
    .gg2d3_legacy_notice$warned <- TRUE
    warning("Unversioned transformed IR retains legacy scale semantics; regenerate with as_d3_ir() for corrected built-space scales.", call. = FALSE)
  }
  for (axis in c("x", "y")) {
    if (is.null(ir$scales[[axis]]$position_space)) ir$scales[[axis]]$position_space <- "data"
  }
  ir
}
