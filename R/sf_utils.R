#' Extract sf geometries from ggplot_build layer data as GeoJSON strings
#'
#' Extracts the sfc geometry column from a data.frame produced by
#' `ggplot_build()$data[[i]]`, normalizes CRS to WGS84 unconditionally (per D-11),
#' and serializes each geometry as a GeoJSON geometry string via
#' `geojsonsf::sfc_geojson()` (per D-10).
#'
#' gg2d3's public sf renderer accepts polygon, point, and line geometry
#' families for `geom_sf()` and projected-anchor annotation support for
#' `geom_sf_text()` and `geom_sf_label()`. Missing CRS emits
#' "geom_sf layer has missing CRS; coordinates will be serialized as-is".
#' Unsupported, empty, invalid, or missing geometries emit
#' "geom_sf layer skipped %d unsupported, empty, invalid, or missing geometries"
#' and are skipped before rendering.
#'
#' @param df A data.frame from `ggplot_build()$data[[i]]` containing an sfc column
#' @return Character vector of GeoJSON geometry strings, one per row
#' @export
extract_sf_geometries <- function(df) {
  if (!requireNamespace("sf", quietly = TRUE)) {
    stop(
      "The 'sf' package is required for geom_sf support. ",
      "Install with: install.packages('sf')",
      call. = FALSE
    )
  }
  if (!requireNamespace("geojsonsf", quietly = TRUE)) {
    stop(
      "The 'geojsonsf' package is required for geom_sf support. ",
      "Install with: install.packages('geojsonsf')",
      call. = FALSE
    )
  }

  # Per D-12: detect geometry column dynamically; sf_column attr is NULL after
  # ggplot_build() so fallback to class-based detection is the primary path
  geom_col_name <- attr(df, "sf_column")
  if (is.null(geom_col_name)) {
    candidates <- names(df)[vapply(df, inherits, logical(1L), "sfc")]
    geom_col_name <- if (length(candidates) > 0L) candidates[[1L]] else NA_character_
  }
  if (is.na(geom_col_name) || is.null(geom_col_name)) {
    stop("Could not find sfc geometry column in sf layer data", call. = FALSE)
  }

  geom_col <- df[[geom_col_name]]

  # Per D-11: unconditional CRS normalization to WGS84
  geom_col <- normalize_to_wgs84(geom_col)

  # Per D-10: use geojsonsf::sfc_geojson() for serialization
  as.character(geojsonsf::sfc_geojson(geom_col))
}


#' Prepare sf geometries for gg2d3 IR
#'
#' Internal helper used by the geom_sf IR path. Filters unsupported or
#' non-renderable rows before GeoJSON serialization, while preserving source row
#' identity for downstream data/geometry joins.
#'
#' Polygon, point, and line geometries are accepted by default for sf layers,
#' including `geom_sf_text()` and `geom_sf_label()` projected-anchor
#' annotations. Missing CRS warns with "geom_sf layer has missing CRS;
#' coordinates will be serialized as-is". Skipped rows warn with "geom_sf layer
#' skipped %d unsupported, empty, invalid, or missing geometries".
#'
#' @param df A data.frame containing an sfc geometry column
#' @param supported_types Character vector of geometry types to retain
#' @param warn Whether to emit user-facing warnings for skipped rows and missing CRS
#' @return A list with filtered data, GeoJSON geometries, normalized geometry,
#'   CRS metadata, dominant accepted geometry type, and sf diagnostics
#' @noRd
sf_supported_geometry_types <- function() {
  c("POLYGON", "MULTIPOLYGON", "POINT", "MULTIPOINT", "LINESTRING", "MULTILINESTRING")
}

sf_geometry_family <- function(types) {
  family <- rep("unsupported", length(types))
  family[types %in% c("POLYGON", "MULTIPOLYGON")] <- "polygon"
  family[types %in% c("POINT", "MULTIPOINT")] <- "point"
  family[types %in% c("LINESTRING", "MULTILINESTRING")] <- "line"
  family
}

prepare_sf_geometry_ir <- function(df,
                                   supported_types = sf_supported_geometry_types(),
                                   warn = TRUE,
                                   source_data = NULL) {
  if (!requireNamespace("sf", quietly = TRUE)) {
    stop(
      "The 'sf' package is required for geom_sf support. ",
      "Install with: install.packages('sf')",
      call. = FALSE
    )
  }
  if (!requireNamespace("geojsonsf", quietly = TRUE)) {
    stop(
      "The 'geojsonsf' package is required for geom_sf support. ",
      "Install with: install.packages('geojsonsf')",
      call. = FALSE
    )
  }

  geom_col_name <- attr(df, "sf_column")
  if (is.null(geom_col_name)) {
    candidates <- names(df)[vapply(df, inherits, logical(1L), "sfc")]
    geom_col_name <- if (length(candidates) > 0L) candidates[[1L]] else NA_character_
  }
  if (is.na(geom_col_name) || is.null(geom_col_name)) {
    stop("Could not find sfc geometry column in sf layer data", call. = FALSE)
  }

  geom_col <- df[[geom_col_name]]
  source_rows <- seq_len(nrow(df))
  geometry_types <- as.character(sf::st_geometry_type(geom_col, by_geometry = TRUE))
  geometry_families <- sf_geometry_family(geometry_types)
  missing_geometry <- is.na(geom_col)
  present_geometry <- !missing_geometry
  empty <- rep(FALSE, length(geom_col))
  valid <- rep(FALSE, length(geom_col))

  if (any(present_geometry)) {
    empty[present_geometry] <- sf::st_is_empty(geom_col[present_geometry])
    valid_present <- tryCatch(
      sf::st_is_valid(geom_col[present_geometry]),
      error = function(e) rlang::abort(
        paste0("Spatial backend failed while validating geometry. ",
               "Check the sf/s2 system libraries: ", conditionMessage(e)),
        class = "gg2d3_spatial_backend_error", parent = e
      )
    )
    valid_present[is.na(valid_present)] <- FALSE
    valid[present_geometry] <- valid_present
  }

  supported <- geometry_types %in% supported_types
  accepted <- supported & !empty & !missing_geometry & valid
  skipped <- !accepted
  missing_crs <- is.na(sf::st_crs(geom_col))

  if (warn && missing_crs) {
    warning(
      "geom_sf layer has missing CRS; coordinates will be serialized as-is",
      call. = FALSE
    )
  }
  if (warn && any(skipped)) {
    warning(
      sprintf(
        "geom_sf layer skipped %d unsupported, empty, invalid, or missing geometries",
        sum(skipped)
      ),
      call. = FALSE
    )
  }

  accepted_geom <- geom_col[accepted]
  accepted_geom <- normalize_to_wgs84(accepted_geom)

  accepted_data <- df[accepted, , drop = FALSE]
  accepted_data[[geom_col_name]] <- accepted_geom
  accepted_data[["row_id"]] <- source_rows[accepted]
  accepted_data[[".sf_family"]] <- geometry_families[accepted]
  accepted_data <- sf_attach_source_fields(
    accepted_data,
    source_data,
    if ("_crosstalkIndex" %in% names(df)) df$`_crosstalkIndex`[accepted] else source_rows[accepted]
  )
  attr(accepted_data, "sf_column") <- geom_col_name

  geometries <- if (length(accepted_geom) > 0L) {
    as.character(geojsonsf::sfc_geojson(accepted_geom))
  } else {
    character()
  }

  accepted_geometry_types <- unique(geometry_types[accepted])
  accepted_geometry_families <- sort(unique(geometry_families[accepted]))
  unsupported_geometry_types <- sort(unique(geometry_types[!supported]))

  skip_reason <- function(i) {
    if (missing_geometry[[i]]) return("missing")
    if (empty[[i]]) return("empty")
    if (!valid[[i]]) return("invalid")
    if (!supported[[i]]) return("unsupported")
    "skipped"
  }
  skipped_details <- lapply(which(skipped), function(i) {
    list(
      row = source_rows[[i]],
      geometry_type = geometry_types[[i]],
      reason = skip_reason(i)
    )
  })

  crs <- sf::st_crs(accepted_geom)
  geom_type <- if (length(accepted_geometry_types) == 0L) {
    NA_character_
  } else if (length(accepted_geometry_types) == 1L) {
    accepted_geometry_types[[1L]]
  } else {
    "GEOMETRY"
  }
  sf_family <- if (length(accepted_geometry_families) == 0L) {
    NA_character_
  } else if (length(accepted_geometry_families) == 1L) {
    accepted_geometry_families[[1L]]
  } else {
    "mixed"
  }

  list(
    data = accepted_data,
    geometries = geometries,
    geometry = accepted_geom,
    crs = list(
      epsg = if (!is.na(crs)) crs$epsg else NA_integer_,
      wkt = if (!is.na(crs)) crs$wkt else NA_character_
    ),
    geom_type = geom_type,
    sf_family = sf_family,
    sf_diagnostics = list(
      accepted_rows = source_rows[accepted],
      skipped_rows = source_rows[skipped],
      skipped = skipped_details,
      missing_crs = missing_crs,
      accepted_geometry_types = sort(accepted_geometry_types),
      accepted_geometry_families = accepted_geometry_families,
      unsupported_geometry_types = unsupported_geometry_types
    )
  )
}


sf_non_geometry_columns <- function(df) {
  if (is.null(df) || !is.data.frame(df) || ncol(df) == 0L) {
    return(character())
  }

  names(df)[!vapply(df, inherits, logical(1L), "sfc")]
}


sf_attach_source_fields <- function(accepted_data, source_data, source_rows) {
  if (is.null(source_data) || !is.data.frame(source_data) || nrow(accepted_data) == 0L) {
    return(accepted_data)
  }
  if (length(source_rows) != nrow(accepted_data) || anyNA(source_rows)) {
    return(accepted_data)
  }
  if (nrow(source_data) < max(source_rows)) {
    return(accepted_data)
  }

  source_cols <- sf_non_geometry_columns(source_data)
  source_cols <- setdiff(source_cols, names(accepted_data))
  if (length(source_cols) == 0L) {
    return(accepted_data)
  }

  source_subset <- source_data[source_rows, source_cols, drop = FALSE]
  for (col_name in source_cols) {
    accepted_data[[col_name]] <- source_subset[[col_name]]
  }

  accepted_data
}


sf_layer_data_rows <- function(df) {
  if (is.null(df) || !nrow(df)) return(list())

  keep_aes <- c(
    "PANEL", "x", "y", "xend", "yend", "xmin", "xmax", "ymin", "ymax",
    "colour", "fill", "size", "alpha", "group", "label",
    "hjust", "vjust", "angle", "fontface", "family",
    "stroke", "shape", "linewidth", "linetype", "lineend",
    "slope", "intercept", "xintercept", "yintercept",
    "lower", "middle", "upper", "outliers", "notchupper", "notchlower",
    "width", "violinwidth", "density", "scaled", "count", "ncount", "ndensity",
    "weight", "stackpos", "binwidth", "countidx", "row_id", ".sf_family"
  )

  keep_aes <- unique(c(keep_aes, sf_non_geometry_columns(df)))
  df <- df[, intersect(keep_aes, names(df)), drop = FALSE]
  col_names <- names(df)
  df[] <- lapply(col_names, function(colname) {
    col <- df[[colname]]
    if (colname == "PANEL") as.integer(col)
    else if (is.factor(col)) as.character(col)
    else if (inherits(col, c("POSIXct", "POSIXt"))) as.numeric(col) * 1000
    else if (inherits(col, "Date")) as.numeric(col) * 86400000
    else if (is.list(col)) I(col)
    else col
  })
  names(df) <- col_names

  rows <- vector("list", nrow(df))
  for (i in seq_len(nrow(df))) {
    row <- lapply(df[i, , drop = FALSE], function(v) v[[1]])
    names(row) <- names(df)
    rows[[i]] <- row
  }
  rows
}


sf_panel_geometries <- function(sf_prepared) {
  panel_geometries <- list()

  if (length(sf_prepared$geometry) > 0L) {
    panel_values <- if ("PANEL" %in% names(sf_prepared$data)) {
      as.integer(sf_prepared$data$PANEL)
    } else {
      rep(1L, length(sf_prepared$geometry))
    }

    for (geom_idx in seq_along(sf_prepared$geometry)) {
      panel_key <- as.character(panel_values[[geom_idx]])
      existing <- panel_geometries[[panel_key]]
      panel_geometries[[panel_key]] <- if (is.null(existing)) {
        sf_prepared$geometry[geom_idx]
      } else {
        c(existing, sf_prepared$geometry[geom_idx])
      }
    }
  }

  panel_geometries
}


sf_layer_ir_payload <- function(df, aes, params, var_names, source_data = NULL) {
  sf_prepared <- prepare_sf_geometry_ir(df, source_data = source_data)

  list(
    layer = list(
      geom           = "sf",
      geom_type      = sf_prepared$geom_type,
      sf_family      = sf_prepared$sf_family,
      geometries     = sf_prepared$geometries,
      data           = sf_layer_data_rows(sf_prepared$data),
      aes            = aes,
      params         = params,
      crs            = sf_prepared$crs,
      sf_diagnostics = sf_prepared$sf_diagnostics,
      var_names      = var_names
    ),
    coord_geometry = sf_prepared$geometry,
    panel_geometries = sf_panel_geometries(sf_prepared)
  )
}


sf_annotation_layer_ir_payload <- function(df, aes, params, var_names, annotation_type, source_data = NULL) {
  if (!annotation_type %in% c("text", "label")) {
    stop("sf annotation_type must be 'text' or 'label'", call. = FALSE)
  }

  sf_prepared <- prepare_sf_geometry_ir(df, source_data = source_data)

  list(
    layer = list(
      geom           = paste0("sf_", annotation_type),
      annotation_type = annotation_type,
      geom_type      = sf_prepared$geom_type,
      sf_family      = sf_prepared$sf_family,
      geometries     = sf_prepared$geometries,
      data           = sf_layer_data_rows(sf_prepared$data),
      aes            = aes,
      params         = params,
      crs            = sf_prepared$crs,
      sf_diagnostics = sf_prepared$sf_diagnostics,
      var_names      = var_names
    ),
    coord_geometry = sf_prepared$geometry,
    panel_geometries = sf_panel_geometries(sf_prepared)
  )
}


gg2d3_collect_sf_geometry <- function(coord, panels, payload) {
  if (length(payload$coord_geometry) > 0L) {
    # Keep one sfc batch per layer for plot bounds, but combine rows within each panel.
    coord[[length(coord) + 1L]] <- payload$coord_geometry
    for (key in names(payload$panel_geometries)) {
      existing <- panels[[key]]
      incoming <- payload$panel_geometries[[key]]
      panels[[key]] <- if (is.null(existing)) incoming else c(existing, incoming)
    }
  }
  list(coord = coord, panels = panels)
}


attach_sf_panel_bboxes <- function(panels, sf_panel_geometries) {
  lapply(panels, function(panel) {
    panel_id <- if (!is.null(panel$PANEL)) panel$PANEL else 1L
    panel_key <- as.character(panel_id)
    panel$sf_bbox <- sf_bbox_values(sf_panel_geometries[[panel_key]])
    panel
  })
}


sf_bbox_values <- function(geom) {
  if (is.null(geom) || length(geom) == 0L) {
    return(NULL)
  }

  unname(as.numeric(sf::st_bbox(geom)))
}


#' Normalize an sfc column to WGS84 (EPSG:4326)
#'
#' Transforms any projected or geographic CRS to EPSG:4326. Returns the input
#' unchanged if it is not an sfc object. If the CRS is already EPSG:4326,
#' no transformation is performed. If an sf geometry has missing CRS, the
#' `geom_sf()` IR path warns "geom_sf layer has missing CRS; coordinates will be
#' serialized as-is" and leaves coordinates unchanged.
#'
#' @param geom_col An sfc geometry column, or any other R object
#' @return The sfc column transformed to EPSG:4326, or the input unchanged if
#'   not an sfc object
#' @export
normalize_to_wgs84 <- function(geom_col) {
  if (!inherits(geom_col, "sfc")) return(geom_col)

  if (!requireNamespace("sf", quietly = TRUE)) {
    stop(
      "The 'sf' package is required for CRS normalization. ",
      "Install with: install.packages('sf')",
      call. = FALSE
    )
  }

  current_crs <- sf::st_crs(geom_col)
  target_crs <- sf::st_crs(4326L)

  if (!is.na(current_crs) && current_crs != target_crs) {
    geom_col <- sf::st_transform(geom_col, 4326L)
  }

  geom_col
}


#' Detect the dominant geometry type in an sf layer
#'
#' Returns the summary geometry type for the sfc column in the data.frame.
#' When the column contains mixed types, `st_geometry_type()` with
#' `by_geometry = FALSE` returns the shared type or "GEOMETRY". gg2d3 renders
#' polygon, point, and line `geom_sf()` families.
#'
#' @param df A data.frame from `ggplot_build()$data[[i]]` containing an sfc column
#' @return Character string such as "MULTIPOLYGON", "POLYGON", "POINT", "LINESTRING", etc.
#' @export
detect_dominant_geom_type <- function(df) {
  if (!requireNamespace("sf", quietly = TRUE)) {
    stop(
      "The 'sf' package is required for geom_sf support. ",
      "Install with: install.packages('sf')",
      call. = FALSE
    )
  }

  # Per D-12: dynamic column detection
  geom_col_name <- attr(df, "sf_column")
  if (is.null(geom_col_name)) {
    candidates <- names(df)[vapply(df, inherits, logical(1L), "sfc")]
    geom_col_name <- if (length(candidates) > 0L) candidates[[1L]] else NA_character_
  }
  if (is.na(geom_col_name) || is.null(geom_col_name)) {
    stop("Could not find sfc geometry column in sf layer data", call. = FALSE)
  }

  as.character(sf::st_geometry_type(df[[geom_col_name]], by_geometry = FALSE))
}


#' Get CRS information from an sf layer's geometry column
#'
#' Returns a list with the EPSG code (integer or NA) and WKT string for
#' the coordinate reference system of the geometry column. Known CRS inputs are
#' normalized to WGS84 in the `geom_sf()` IR path; missing CRS layers warn that
#' coordinates will be serialized as-is.
#'
#' @param df A data.frame from `ggplot_build()$data[[i]]` containing an sfc column
#' @return A list with fields:
#'   - `epsg`: integer EPSG code, or `NA_integer_` if not available
#'   - `wkt`: character WKT2 string, or `NA_character_` if not available
#' @export
get_layer_crs <- function(df) {
  if (!requireNamespace("sf", quietly = TRUE)) {
    stop(
      "The 'sf' package is required for geom_sf support. ",
      "Install with: install.packages('sf')",
      call. = FALSE
    )
  }

  # Per D-12: dynamic column detection
  geom_col_name <- attr(df, "sf_column")
  if (is.null(geom_col_name)) {
    candidates <- names(df)[vapply(df, inherits, logical(1L), "sfc")]
    geom_col_name <- if (length(candidates) > 0L) candidates[[1L]] else NA_character_
  }
  if (is.na(geom_col_name) || is.null(geom_col_name)) {
    stop("Could not find sfc geometry column in sf layer data", call. = FALSE)
  }

  crs <- sf::st_crs(df[[geom_col_name]])

  list(
    epsg = if (!is.na(crs)) crs$epsg else NA_integer_,
    wkt  = if (!is.na(crs)) crs$wkt  else NA_character_
  )
}
