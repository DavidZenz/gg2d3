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
