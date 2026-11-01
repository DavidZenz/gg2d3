# Secondary view breaks are already in primary built-coordinate space.
gg2d3_ir_secondary_axis <- function(view, transform) {
  if (is.null(view)) return(NULL)
  breaks <- tryCatch(view$get_breaks(), error = function(e) NULL)
  labels <- tryCatch(view$get_labels(), error = function(e) NULL)
  if (is.null(breaks) || length(breaks) != length(labels)) return(NULL)
  keep <- !is.na(breaks) & !is.na(labels)
  if (is.numeric(breaks)) keep <- keep & is.finite(breaks)
  name <- view$name
  if (is.null(name) || inherits(name, "waiver")) name <- ""
  list(enabled = TRUE, breaks = unname(gg2d3_ir_convert_temporal_values(breaks[keep], transform)),
       labels = unname(as.character(labels[keep])), label = as.character(name),
       label_space = "precomputed")
}
