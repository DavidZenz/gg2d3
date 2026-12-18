#!/usr/bin/env Rscript

fail <- function(message) {
  stop(message, call. = FALSE)
}

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L || !args[[1L]] %in% c("baseline", "final")) {
  fail("usage: 61-observe.R baseline|final")
}
mode <- args[[1L]]

script_arg <- grep("^--file=", commandArgs(), value = TRUE)
script_path <- normalizePath(sub("^--file=", "", script_arg[[1L]]), mustWork = TRUE)
phase_dir <- dirname(script_path)
project_root <- normalizePath(file.path(phase_dir, "../../.."), mustWork = TRUE)
setwd(project_root)

required_env <- c(
  NOT_CRAN = "true",
  GG2D3_BROWSER_VISUAL_SMOKE = "true",
  GG2D3_BROWSER_VISUAL_CI = "true"
)
if (!identical(unname(Sys.getenv(names(required_env), unset = "")), unname(required_env))) {
  fail("observation requires NOT_CRAN=true, GG2D3_BROWSER_VISUAL_SMOKE=true, and GG2D3_BROWSER_VISUAL_CI=true")
}
if (!requireNamespace("chromote", quietly = TRUE)) fail("chromote package is not installed")
if (!requireNamespace("jsonlite", quietly = TRUE)) fail("jsonlite package is not installed")

stage_dir <- tempfile(pattern = paste0("phase61-observe-", mode, "-"), tmpdir = tempdir())
if (!dir.create(stage_dir, recursive = TRUE)) fail("could not create observation staging directory")
on.exit(unlink(stage_dir, recursive = TRUE, force = TRUE), add = TRUE)

rscript <- Sys.which("Rscript")
if (!nzchar(rscript)) rscript <- file.path(R.home("bin"), "Rscript")
gate_path <- file.path(phase_dir, "61-gate.R")
run_gate <- function(...) {
  output <- suppressWarnings(system2(
    rscript,
    c("--vanilla", gate_path, ...),
    stdout = TRUE,
    stderr = TRUE
  ))
  status <- attr(output, "status")
  if (is.null(status)) status <- 0L
  if (status != 0L) fail(paste(c("Phase 61 gate rejected observation:", output), collapse = "\n"))
  cat(paste(output, collapse = "\n"), "\n", sep = "")
}

gate_stage <- if (identical(mode, "baseline")) {
  state_path <- file.path(phase_dir, "61-CLASSIFICATION.json")
  if (file.exists(state_path)) {
    state <- jsonlite::fromJSON(state_path, simplifyVector = FALSE)
    if (identical(state$browser_evidence, "observed")) "pending-review" else "preflight-passed"
  } else {
    "preflight-passed"
  }
} else {
  "implementation-complete"
}
if (identical(gate_stage, "preflight-passed")) {
  run_gate("validate", gate_stage, "--allow", "tests/testthat/helper-browser-polygon.R")
} else {
  run_gate("validate", gate_stage)
}

pkgload::load_all(quiet = TRUE)
source("tests/testthat/helper-browser-visual.R")
source("tests/testthat/helper-browser-polygon.R")

plot <- phase61_polygon_donut_plot()
built <- ggplot2::ggplot_build(plot)
built_rows <- built$data[[1L]]
rule <- built$plot$layers[[1L]]$geom_params$rule
expected_subgroups <- rep(c("outer", "inner"), each = 5L)
if (nrow(built_rows) != 10L || !identical(as.character(built_rows$subgroup), expected_subgroups) ||
    !identical(rule, "evenodd")) {
  fail("the fixed donut fixture no longer has 10 ordered built rows and the evenodd rule")
}

ir <- as_d3_ir(plot)
ir_layer <- ir$layers[[1L]]
if (!identical(ir_layer$geom, "polygon")) fail("the donut did not produce a polygon IR layer")

json_value <- function(value) {
  text <- as.character(jsonlite::toJSON(value, auto_unbox = TRUE, null = "null", na = "null"))
  jsonlite::fromJSON(text, simplifyVector = FALSE)
}

sha256_file <- function(path) {
  shasum <- Sys.which("shasum")
  sha256sum <- Sys.which("sha256sum")
  if (nzchar(shasum)) {
    output <- suppressWarnings(system2(shasum, c("-a", "256", path), stdout = TRUE, stderr = TRUE))
  } else if (nzchar(sha256sum)) {
    output <- suppressWarnings(system2(sha256sum, path, stdout = TRUE, stderr = TRUE))
  } else {
    fail("neither shasum nor sha256sum is available")
  }
  status <- attr(output, "status")
  if (!is.null(status) && status != 0L) fail(paste("SHA-256 failed for", path))
  value <- strsplit(output[[1L]], "[[:space:]]+")[[1L]][[1L]]
  if (!grepl("^[[:xdigit:]]{64}$", value)) fail(paste("invalid SHA-256 output for", path))
  tolower(value)
}

sha256_text <- function(text) {
  path <- tempfile(pattern = "phase61-fingerprint-", tmpdir = stage_dir)
  on.exit(unlink(path, force = TRUE), add = TRUE)
  writeBin(charToRaw(enc2utf8(text)), path)
  sha256_file(path)
}

png_dimensions <- function(path) {
  bytes <- readBin(path, what = "raw", n = 24L)
  if (length(bytes) != 24L || !identical(bytes[1:8], as.raw(c(137, 80, 78, 71, 13, 10, 26, 10)))) {
    fail(paste("invalid PNG artifact:", path))
  }
  as.integer(vapply(c(17:20, 21:24), function(i) as.integer(bytes[[i]]), integer(1)))
}

png_info <- function(path) {
  dimensions <- png_dimensions(path)
  width <- sum(dimensions[1:4] * 256^(3:0))
  height <- sum(dimensions[5:8] * 256^(3:0))
  list(path = basename(path), width = width, height = height, bytes = file.info(path)$size, sha256 = sha256_file(path))
}

prefix <- paste0("phase61-donut-", mode)
widget_width <- 1000L
widget_height <- 625L
browser_margin <- 40L
reference_path <- file.path(stage_dir, paste0(prefix, "-reference.png"))
live_path <- file.path(stage_dir, paste0(prefix, "-live.png"))
dom_path <- file.path(stage_dir, paste0(prefix, "-live-dom.json"))
html_path <- file.path(stage_dir, paste0(prefix, ".html"))

ggplot2::ggsave(
  filename = reference_path,
  plot = plot,
  width = 8,
  height = 5,
  units = "in",
  dpi = 125,
  bg = "white",
  limitsize = FALSE
)

widget <- gg2d3(plot, width = widget_width, height = widget_height)
htmlwidgets::saveWidget(
  widget,
  file = html_path,
  selfcontained = FALSE,
  libdir = paste0(prefix, "-libs"),
  title = "Phase 61 polygon comparison"
)

browser_logs <- NULL
live_dom <- NULL
session <- NULL
tryCatch({
  session <- chromote::ChromoteSession$new(
    width = widget_width + 2L * browser_margin,
    height = widget_height + 2L * browser_margin
  )
  browser_logs <- browser_visual_console_collector(session)
  session$go_to(browser_visual_file_url(html_path), delay = 0.25)

  eval_js <- function(code) {
    result <- session$Runtime$evaluate(code, returnByValue = TRUE, awaitPromise = TRUE)
    if (!is.null(result$exceptionDetails)) fail(result$exceptionDetails$text)
    result$result$value
  }

  deadline <- Sys.time() + 30
  ready <- FALSE
  repeat {
    ready <- isTRUE(eval_js("Boolean(document.querySelector('svg') && document.querySelector('.panel'))"))
    if (ready) break
    if (Sys.time() >= deadline) fail("timed out waiting for the gg2d3 SVG panel")
    Sys.sleep(0.25)
  }

  dom_text <- eval_js(paste0(
    "JSON.stringify((() => {",
    "const svg=document.querySelector('svg');",
    "const paths=Array.from(document.querySelectorAll('path.geom-polygon'));",
    "return {pathCount:paths.length,svg:{width:svg.getAttribute('width'),height:svg.getAttribute('height'),viewBox:svg.getAttribute('viewBox'),rect:svg.getBoundingClientRect().toJSON()},",
    "paths:paths.map(p=>({d:p.getAttribute('d'),fill:p.getAttribute('fill'),stroke:p.getAttribute('stroke'),strokeWidth:p.getAttribute('stroke-width'),fillRule:p.getAttribute('fill-rule'),computedFillRule:getComputedStyle(p).fillRule,clipPath:p.getAttribute('clip-path'),className:p.getAttribute('class')}))};",
    "})())"
  ))
  live_dom <- jsonlite::fromJSON(dom_text, simplifyVector = FALSE)
  session$screenshot(filename = live_path, selector = "svg", region = "content")
  logs <- browser_logs()
  error_entries <- Filter(function(entry) {
    identical(entry$source, "Runtime.exceptionThrown") ||
      identical(entry$type, "exception") || identical(entry$type, "error") || identical(entry$type, "assert")
  }, logs)
  if (length(error_entries)) {
    fail(paste("browser errors were captured:", paste(vapply(error_entries, function(entry) entry$message %||% "", character(1)), collapse = "; ")))
  }
  live_dom$browser_logs <- json_value(logs)
}, error = function(error) {
  if (!is.null(session)) try(session$close(), silent = TRUE)
  stop(error)
})
if (!is.null(session)) try(session$close(), silent = TRUE)

required_artifacts <- c(reference_path, live_path)
if (any(!file.exists(required_artifacts)) || any(file.info(required_artifacts)$size <= 0)) {
  fail("reference or live PNG is missing or empty")
}
reference_info <- png_info(reference_path)
live_info <- png_info(live_path)
if (!identical(c(reference_info$width, reference_info$height), c(live_info$width, live_info$height))) {
  fail(paste0(
    "reference and live PNG dimensions must match (reference ", reference_info$width, "x", reference_info$height,
    ", live ", live_info$width, "x", live_info$height, ")"
  ))
}

fixture_fingerprint <- sha256_text(as.character(jsonlite::toJSON(
  list(
    x = as.numeric(built_rows$x),
    y = as.numeric(built_rows$y),
    group = as.character(built_rows$group),
    subgroup = as.character(built_rows$subgroup),
    rule = rule
  ),
  auto_unbox = TRUE,
  null = "null"
)))

dom_summary <- list(
  schema_version = 1L,
  mode = mode,
  fixture_fingerprint = fixture_fingerprint,
  fixture = list(
    row_count = nrow(built_rows),
    expected_subgroups = expected_subgroups,
    rule = rule
  ),
  ggplot2 = list(
    built_rows = json_value(built_rows),
    rule = rule
  ),
  gg2d3_ir = list(
    geom = ir_layer$geom,
    rows = json_value(ir_layer$data),
    params = json_value(ir_layer$params)
  ),
  live_svg = live_dom,
  artifacts = list(
    reference = reference_info,
    live = live_info
  )
)
jsonlite::write_json(dom_summary, dom_path, auto_unbox = TRUE, pretty = TRUE, null = "null", na = "null")

if (!file.exists(dom_path) || file.info(dom_path)$size <= 0) fail("DOM summary was not written")
publish_command <- if (identical(mode, "baseline")) "publish-baseline" else "publish-final"
run_gate(publish_command, stage_dir)
cat("Observation complete; staged reference, live PNG, and DOM evidence were published by 61-gate.R.\n")
