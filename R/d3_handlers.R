#' Add custom JavaScript event handlers to the plot
#'
#' Handlers receive public data rows for rendered marks. Ordinary
#' `geom_polygon()` paths and `geom_sf()` polygon-family, point-family,
#' line-family, `geom_sf_text()`, and `geom_sf_label()` marks reuse the
#' existing callback path and pass sanitized source-row payloads to custom
#' JavaScript callbacks and Shiny-style `shiny_id` click updates without
#' exposing renderer-private fields.
#'
#' @param widget A gg2d3 widget.
#' @param click Optional JS function string for click events.
#' @param mouseover Optional JS function string for mouseover events.
#' @param mouseout Optional JS function string for mouseout events.
#' @param shiny_id Optional string. If provided, clicking a mark will
#'   automatically update a Shiny input with this ID.
#' @return The modified widget.
#' @export
d3_handlers <- function(widget, click = NULL, mouseover = NULL, mouseout = NULL, shiny_id = NULL) {
  if (!inherits(widget, "gg2d3")) {
    stop("d3_handlers must be applied to a gg2d3 widget", call. = FALSE)
  }

  if (is.null(widget$x$interactivity)) {
    widget$x$interactivity <- list()
  }

  widget$x$interactivity$handlers <- list(
    click = click,
    mouseover = mouseover,
    mouseout = mouseout,
    shiny_id = shiny_id
  )


  widget
}
