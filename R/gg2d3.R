#' Render a ggplot as a D3 widget
#'
#' gg2d3 supports ordinary `geom_polygon()` as grouped closed SVG paths,
#' ordinary `geom_label()` as bounded SVG label groups, `geom_rect()` and
#' `geom_tile()` edge behavior for the shipped Cartesian scale and
#' panel-clipping contract, and `geom_sf()` polygon-family (`POLYGON`,
#' `MULTIPOLYGON`), point-family (`POINT`, `MULTIPOINT`), and line-family
#' (`LINESTRING`, `MULTILINESTRING`) layers. `geom_sf_text()` and
#' `geom_sf_label()` render labels at projected anchors aligned with the
#' existing sf panel projection.
#'
#' For one polygon with one interior hole, use one `group` and two ordered
#' rings with distinct `subgroup` values such as `"outer"` and `"inner"`.
#' Each ring closes separately in the same SVG path. The ggplot2 fill rules
#' `"evenodd"` and `"winding"` map to SVG `evenodd` and `nonzero`, respectively.
#' gg2d3 does not infer or repair polygon topology.
#'
#' Detailed caveats for polygon topology, rect/tile transformed-scale behavior,
#' ordinary label placement, sf annotation placement, path-following text, and
#' map features are described in the package vignettes.
#' v1.13 browser validation is R/testthat/chromote based and may skip cleanly
#' when optional local tooling is unavailable.
#'
#' Changed payloads are redrawn. Configured interactions are reattached after
#' rendering and resizing; local zoom and brush reset, while compatible legend
#' filters and external Crosstalk selection are retained. Width and height follow
#' the actual widget container.
#'
#' @param x ggplot object or IR list from as_d3_ir(). New IR is version 1;
#'   unversioned lists retain legacy scale semantics. Regenerate transformed
#'   legacy IR with as_d3_ir() for corrected scale behavior.
#' @param width Optional widget width passed to htmlwidgets.
#' @param height Optional widget height passed to htmlwidgets.
#' @param elementId Optional htmlwidgets element id.
#'
#' @export
gg2d3 <- function(x, width = NULL, height = NULL, elementId = NULL) {
  # Detect crosstalk SharedData
  crosstalk_key <- NULL
  crosstalk_group <- NULL

  if (inherits(x, "ggplot")) {
    # Check if ggplot's data is SharedData
    if (requireNamespace("crosstalk", quietly = TRUE) && crosstalk::is.SharedData(x$data)) {
      crosstalk_key <- x$data$key()
      crosstalk_group <- x$data$groupName()
      # Replace SharedData with its underlying data frame for ggplot_build()
      x$data <- x$data$origData()
      x <- gg2d3_add_crosstalk_identity(x, crosstalk_key)
    }
    ir <- as_d3_ir(x)
  } else if (is.list(x) && !is.null(x$scales) && !is.null(x$layers)) {
    ir <- normalize_ir(x)
  } else {
    stop("Provide a ggplot object or a valid IR list.")
  }

  # Add crosstalk metadata to widget payload
  widget_data <- list(ir = ir)
  if (!is.null(crosstalk_key)) {
    widget_data$crosstalk_key <- crosstalk_key
    widget_data$crosstalk_group <- crosstalk_group
    widget_data$crosstalk_identity <- "source"
  }

  # IMPORTANT: do NOT jsonlite::toJSON() here. htmlwidgets will serialize it.
  widget <- htmlwidgets::createWidget(
    name = "gg2d3",
    x = widget_data,
    width = width, height = height, package = "gg2d3", elementId = elementId
  )

  # Add Crosstalk dependencies when SharedData detected
  if (!is.null(crosstalk_key)) {
    widget$dependencies <- c(widget$dependencies, crosstalk::crosstalkLibs())
  }

  return(widget)
}

# Preserve keys as an extra, private built aesthetic so ggplot2 carries them
# through row reordering and facet assignment. Statistical aggregation has no
# unambiguous source-row identity and is intentionally left unkeyed.
gg2d3_add_crosstalk_identity <- function(plot, keys) {
  source <- plot$data
  if (!is.data.frame(source) || nrow(source) != length(keys)) return(plot)
  column <- "_gg2d3_source_key"
  while (column %in% names(source)) column <- paste0(column, "_")
  source[[column]] <- seq_along(keys)
  attr(plot, "gg2d3_source_keys") <- as.character(keys)
  plot$data <- source
  plot$layers <- lapply(plot$layers, function(layer) {
    layer_data <- layer$data
    row_preserving <- inherits(layer$stat, "StatIdentity") ||
      inherits(layer$stat, "StatSfCoordinates") || inherits(layer$stat, "StatSf")
    if (!row_preserving) return(layer)
    if (is.function(layer_data)) {
      # Evaluate a layer data function once, just as ggplot_build normally does.
      layer_data <- layer_data(source)
      copy <- ggplot2::ggproto(NULL, layer)
      copy$data <- layer_data
      if (!is.data.frame(layer_data) || !column %in% names(layer_data)) return(copy)
    } else {
      if (!is.null(layer_data) && !inherits(layer_data, "waiver")) return(layer)
      copy <- ggplot2::ggproto(NULL, layer)
    }
    mapping <- if (is.null(layer$mapping)) ggplot2::aes() else layer$mapping
    mapping$.gg2d3_key <- rlang::new_quosure(rlang::sym(column), env = rlang::empty_env())
    copy$mapping <- mapping
    copy
  })
  plot
}
