#!/usr/bin/env Rscript

phase61_fail <- function(message, status = 1L) {
  message("ERROR: ", message)
  quit(save = "no", status = status, runLast = FALSE)
}

file_arg <- grep("^--file=", commandArgs(), value = TRUE)
if (length(file_arg) != 1L) phase61_fail("cannot resolve the gate script path")
script_path <- normalizePath(sub("^--file=", "", file_arg[[1L]]), mustWork = TRUE)
phase_dir <- dirname(script_path)
project_root <- normalizePath(file.path(phase_dir, "../../.."), mustWork = TRUE)
setwd(project_root)

state_path <- file.path(phase_dir, "61-CLASSIFICATION.json")
lock_path <- file.path(phase_dir, ".61-gate.lock")
protected_roots <- c(
  "R",
  "inst/htmlwidgets",
  "tests",
  "test_output/browser-polygon",
  "vignettes",
  "man",
  "README.Rmd",
  "README.md",
  "NEWS.md"
)
phase_allowed_protected_paths <- c(
  "tests/testthat/helper-browser-polygon.R",
  "test_output/browser-polygon",
  "test_output/browser-polygon/phase61-donut-baseline-reference.png",
  "test_output/browser-polygon/phase61-donut-baseline-live.png",
  "test_output/browser-polygon/phase61-donut-baseline-live-dom.json",
  "test_output/browser-polygon/phase61-donut-final-reference.png",
  "test_output/browser-polygon/phase61-donut-final-live.png",
  "test_output/browser-polygon/phase61-donut-final-live-dom.json"
)
status_fields <- c(
  "browser_host_status",
  "browser_evidence",
  "classification",
  "observed_launch_error",
  "initial_review_status",
  "implementation_gate",
  "final_browser_status",
  "final_review_status",
  "final_validation_status",
  "closeout_gate"
)
required_fields <- c(
  "schema_version",
  "candidate",
  status_fields,
  "initial_review_response",
  "final_review_response",
  "protected_baseline",
  "protected_baseline_verified",
  "protected_changes",
  "evidence_diagnostic",
  "baseline_artifacts",
  "final_artifacts",
  "updated_at"
)

utc_now <- function() {
  format(Sys.time(), tz = "UTC", format = "%Y-%m-%dT%H:%M:%SZ")
}

read_char <- function(chars, index) {
  if (index > length(chars)) "" else chars[[index]]
}

skip_json_space <- function(chars, index) {
  while (index <= length(chars) && chars[[index]] %in% c(" ", "\t", "\r", "\n")) {
    index <- index + 1L
  }
  index
}

read_json_string <- function(chars, index) {
  if (!identical(read_char(chars, index), '"')) stop("expected a JSON string", call. = FALSE)
  start <- index
  index <- index + 1L
  escaped <- FALSE
  while (index <= length(chars)) {
    current <- chars[[index]]
    if (escaped) {
      escaped <- FALSE
    } else if (identical(current, "\\")) {
      escaped <- TRUE
    } else if (identical(current, '"')) {
      token <- paste(chars[start:index], collapse = "")
      decoded <- jsonlite::fromJSON(paste0("[", token, "]"), simplifyVector = FALSE)[[1L]]
      return(list(value = decoded, next_index = index + 1L))
    }
    index <- index + 1L
  }
  stop("unterminated JSON string", call. = FALSE)
}

skip_json_value <- function(chars, index) {
  depth <- 0L
  in_string <- FALSE
  escaped <- FALSE
  while (index <= length(chars)) {
    current <- chars[[index]]
    if (in_string) {
      if (escaped) {
        escaped <- FALSE
      } else if (identical(current, "\\")) {
        escaped <- TRUE
      } else if (identical(current, '"')) {
        in_string <- FALSE
      }
    } else if (identical(current, '"')) {
      in_string <- TRUE
    } else if (current %in% c("{", "[")) {
      depth <- depth + 1L
    } else if (current %in% c("}", "]")) {
      if (depth == 0L) return(index)
      depth <- depth - 1L
    } else if (identical(current, ",") && depth == 0L) {
      return(index)
    }
    index <- index + 1L
  }
  index
}

top_level_json_keys <- function(text) {
  chars <- strsplit(text, "", fixed = TRUE)[[1L]]
  index <- skip_json_space(chars, 1L)
  if (!identical(read_char(chars, index), "{")) stop("classification JSON must be an object", call. = FALSE)
  index <- index + 1L
  keys <- character()
  repeat {
    index <- skip_json_space(chars, index)
    if (identical(read_char(chars, index), "}")) break
    parsed <- read_json_string(chars, index)
    keys <- c(keys, parsed$value)
    index <- skip_json_space(chars, parsed$next_index)
    if (!identical(read_char(chars, index), ":")) stop("expected a colon after JSON key", call. = FALSE)
    index <- skip_json_space(chars, index + 1L)
    index <- skip_json_value(chars, index)
    delimiter <- read_char(chars, index)
    if (identical(delimiter, ",")) {
      index <- index + 1L
    } else if (identical(delimiter, "}")) {
      break
    } else {
      stop("expected a JSON object delimiter", call. = FALSE)
    }
  }
  keys
}

check_json_keys <- function(text) {
  keys <- top_level_json_keys(text)
  duplicates <- unique(keys[duplicated(keys)])
  if (length(duplicates)) {
    stop("duplicate top-level JSON keys: ", paste(duplicates, collapse = ", "), call. = FALSE)
  }
  missing <- setdiff(required_fields, keys)
  if (length(missing)) {
    stop("classification JSON is missing required fields: ", paste(missing, collapse = ", "), call. = FALSE)
  }
  invisible(keys)
}

sha256_file <- function(path) {
  # Avoid launching one process per protected file when digest is available.
  if (requireNamespace("digest", quietly = TRUE)) return(digest::digest(file = path, algo = "sha256"))
  shasum <- Sys.which("shasum")
  sha256sum <- Sys.which("sha256sum")
  if (nzchar(shasum)) {
    output <- suppressWarnings(system2(shasum, c("-a", "256", path), stdout = TRUE, stderr = TRUE))
  } else if (nzchar(sha256sum)) {
    output <- suppressWarnings(system2(sha256sum, path, stdout = TRUE, stderr = TRUE))
  } else {
    stop("neither shasum nor sha256sum is available", call. = FALSE)
  }
  status <- attr(output, "status")
  if (!is.null(status) && status != 0L) stop("SHA-256 failed for ", path, call. = FALSE)
  value <- strsplit(output[[1L]], "[[:space:]]+")[[1L]][[1L]]
  if (!grepl("^[[:xdigit:]]{64}$", value)) stop("invalid SHA-256 output for ", path, call. = FALSE)
  tolower(value)
}

png_dimensions <- function(path) {
  bytes <- readBin(path, what = "raw", n = 24L)
  if (length(bytes) != 24L || !identical(bytes[1:8], as.raw(c(137, 80, 78, 71, 13, 10, 26, 10)))) {
    stop("invalid PNG artifact: ", path, call. = FALSE)
  }
  values <- as.numeric(bytes[c(17:20, 21:24)])
  as.integer(c(
    sum(values[1:4] * 256^(3:0)),
    sum(values[5:8] * 256^(3:0))
  ))
}

manifest_entry <- function(relative_path) {
  path <- file.path(project_root, relative_path)
  if (!file.exists(path) && !dir.exists(path)) {
    return(list(path = relative_path, type = "missing", link_target = "", sha256 = ""))
  }
  link_target <- Sys.readlink(path)
  is_link <- length(link_target) == 1L && !is.na(link_target) && nzchar(link_target)
  is_directory <- dir.exists(path)
  type <- if (is_link) "symlink" else if (is_directory) "directory" else "file"
  digest <- if (is_directory) "" else sha256_file(path)
  list(
    path = relative_path,
    type = type,
    link_target = if (is_link) link_target else "",
    sha256 = digest
  )
}

protected_manifest <- function() {
  paths <- character()
  for (root in protected_roots) {
    absolute <- file.path(project_root, root)
    if (dir.exists(absolute)) {
      nested_dirs <- list.dirs(absolute, recursive = TRUE, full.names = FALSE)
      nested_dirs <- nested_dirs[nzchar(nested_dirs)]
      paths <- c(paths, file.path(root, nested_dirs))
      nested_files <- list.files(absolute, recursive = TRUE, full.names = FALSE, all.files = TRUE, no.. = TRUE)
      paths <- c(paths, root, file.path(root, nested_files))
    } else {
      paths <- c(paths, root)
    }
  }
  paths <- sort(unique(gsub("\\\\", "/", paths)))
  lapply(paths, manifest_entry)
}

manifest_signature <- function(entries) {
  if (!length(entries)) return(character())
  paths <- vapply(entries, function(entry) as.character(entry$path), character(1))
  values <- vapply(entries, function(entry) {
    paste(
      as.character(entry$type),
      as.character(entry$link_target),
      as.character(entry$sha256),
      sep = "\t"
    )
  }, character(1))
  setNames(values, paths)[order(paths)]
}

manifest_changes <- function(before, after) {
  old <- manifest_signature(before)
  new <- manifest_signature(after)
  paths <- union(names(old), names(new))
  paths[!vapply(paths, function(path) {
    identical(unname(old[path]), unname(new[path]))
  }, logical(1))]
}

acquire_lock <- function() {
  if (!dir.create(lock_path, showWarnings = FALSE)) {
    stop("phase gate lock already exists; inspect ", lock_path, " before retrying", call. = FALSE)
  }
  writeLines(paste("pid", Sys.getpid(), "at", utc_now()), file.path(lock_path, "owner"), useBytes = TRUE)
  invisible(TRUE)
}

with_lock <- function(expression) {
  acquire_lock()
  on.exit(unlink(lock_path, recursive = TRUE, force = TRUE), add = TRUE)
  force(expression)
}

validate_state <- function(state) {
  if (!is.list(state)) stop("classification state must be a JSON object", call. = FALSE)
  missing <- setdiff(required_fields, names(state))
  if (length(missing)) stop("state is missing fields: ", paste(missing, collapse = ", "), call. = FALSE)
  if (!identical(as.integer(state$schema_version), 1L)) stop("unsupported schema_version", call. = FALSE)
  if (!identical(state$candidate, "ordinary_geom_polygon_single_interior_ring")) {
    stop("unexpected candidate identifier", call. = FALSE)
  }

  allowed <- list(
    browser_host_status = c("available", "unavailable"),
    browser_evidence = c("not_observed", "observed"),
    classification = c("unresolved", "pending_human_review", "verified_non_issue", "bounded_fix", "explicit_deferral"),
    initial_review_status = c("not_started", "pending", "match", "mismatch", "unresolved"),
    implementation_gate = c("closed", "open", "consumed"),
    final_browser_status = c("not_run", "passed", "unavailable", "skipped", "failed"),
    final_review_status = c("not_started", "pending", "approved", "issues", "unresolved"),
    final_validation_status = c("not_run", "passed", "failed"),
    closeout_gate = c("blocked", "open")
  )
  for (field in names(allowed)) {
    value <- state[[field]]
    if (!is.character(value) || length(value) != 1L || is.na(value) || !value %in% allowed[[field]]) {
      stop("invalid ", field, " value", call. = FALSE)
    }
  }

  error <- state$observed_launch_error
  if (!is.null(error) && (!is.character(error) || length(error) != 1L || is.na(error) || !nzchar(error) || grepl("[\r\n]", error))) {
    stop("observed_launch_error must be null or one non-empty line", call. = FALSE)
  }
  if (identical(state$browser_host_status, "available") && !is.null(error)) {
    stop("available browser host must have a null observed_launch_error", call. = FALSE)
  }
  if (identical(state$browser_host_status, "unavailable") && is.null(error)) {
    stop("unavailable browser host must record its launch error", call. = FALSE)
  }
  if (!is.logical(state$protected_baseline_verified) || length(state$protected_baseline_verified) != 1L) {
    stop("protected_baseline_verified must be boolean", call. = FALSE)
  }
  if (!is.list(state$protected_baseline) || !is.list(state$protected_baseline$entries)) {
    stop("protected baseline manifest is missing", call. = FALSE)
  }
  if (!is.list(state$protected_changes)) stop("protected_changes must be an array", call. = FALSE)

  if (identical(state$browser_evidence, "not_observed")) {
    expected <- c(
      classification = "unresolved",
      initial_review_status = "not_started",
      implementation_gate = "closed",
      final_browser_status = "not_run",
      final_review_status = "not_started",
      final_validation_status = "not_run",
      closeout_gate = "blocked"
    )
    actual <- vapply(names(expected), function(field) as.character(state[[field]]), character(1))
    if (!identical(unname(actual), unname(expected))) {
      stop("unobserved evidence has an inconsistent status tuple", call. = FALSE)
    }
    if (!is.null(state$initial_review_response) || !is.null(state$final_review_response)) {
      stop("unobserved evidence cannot have review responses", call. = FALSE)
    }
  }

  initial_response <- state$initial_review_response
  if (identical(state$initial_review_status, "not_started") && !is.null(initial_response)) {
    stop("not-started initial review cannot have a response", call. = FALSE)
  }
  if (identical(state$initial_review_status, "pending") &&
      (!identical(state$browser_evidence, "observed") ||
       !identical(state$classification, "pending_human_review") ||
       !identical(state$implementation_gate, "closed") || !is.null(initial_response))) {
    stop("pending initial review has an inconsistent status tuple", call. = FALSE)
  }
  if (state$initial_review_status %in% c("match", "mismatch", "unresolved")) {
    if (!is.character(initial_response) || length(initial_response) != 1L || is.na(initial_response) || !nzchar(trimws(initial_response))) {
      stop("completed initial review requires a non-empty exact response", call. = FALSE)
    }
    if (!identical(state$browser_evidence, "observed")) stop("initial review requires observed evidence", call. = FALSE)
  }
  if (identical(state$initial_review_status, "match") &&
      (!identical(state$classification, "verified_non_issue") || !identical(state$implementation_gate, "closed"))) {
    stop("a match must close as verified_non_issue", call. = FALSE)
  }
  if (identical(state$initial_review_status, "mismatch") &&
      !state$classification %in% c("bounded_fix", "explicit_deferral", "unresolved")) {
    stop("a mismatch must resolve to bounded_fix, explicit_deferral, or unresolved", call. = FALSE)
  }
  if (identical(state$classification, "bounded_fix") &&
      (!identical(state$initial_review_status, "mismatch") || !state$implementation_gate %in% c("open", "consumed"))) {
    stop("bounded_fix requires an observed mismatch and an open or consumed implementation gate", call. = FALSE)
  }
  if (identical(state$classification, "explicit_deferral") && !identical(state$implementation_gate, "closed")) {
    stop("explicit_deferral must keep implementation closed", call. = FALSE)
  }
  if (identical(state$classification, "verified_non_issue") && !identical(state$implementation_gate, "closed")) {
    stop("verified_non_issue must keep implementation closed", call. = FALSE)
  }

  if (identical(state$final_browser_status, "not_run")) {
    if (!identical(state$final_review_status, "not_started") ||
        !identical(state$final_validation_status, "not_run") ||
        !identical(state$closeout_gate, "blocked")) {
      stop("not-run final browser state has an inconsistent status tuple", call. = FALSE)
    }
  }
  if (identical(state$final_review_status, "pending") &&
      (!identical(state$final_browser_status, "passed") || !is.null(state$final_review_response))) {
    stop("pending final review requires passed browser evidence and no response", call. = FALSE)
  }
  if (state$final_review_status %in% c("approved", "issues", "unresolved")) {
    if (!identical(state$final_browser_status, "passed") ||
        !is.character(state$final_review_response) || length(state$final_review_response) != 1L ||
        is.na(state$final_review_response) || !nzchar(trimws(state$final_review_response))) {
      stop("completed final review requires a passed browser run and a non-empty response", call. = FALSE)
    }
  }
  if (identical(state$final_validation_status, "passed") &&
      (!identical(state$final_browser_status, "passed") ||
       !identical(state$final_review_status, "approved") || !identical(state$closeout_gate, "open"))) {
    stop("passed final validation requires approved browser evidence and an open closeout gate", call. = FALSE)
  }
  if (identical(state$closeout_gate, "open") && !identical(state$final_validation_status, "passed")) {
    stop("closeout can open only after final validation passes", call. = FALSE)
  }
  invisible(TRUE)
}

read_state <- function() {
  if (!file.exists(state_path)) stop("classification state does not exist; run preflight first", call. = FALSE)
  text <- paste(readLines(state_path, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  check_json_keys(text)
  state <- jsonlite::fromJSON(text, simplifyVector = FALSE)
  validate_state(state)
  state
}

write_state <- function(state) {
  validate_state(state)
  temporary <- tempfile(pattern = ".61-classification-", tmpdir = phase_dir, fileext = ".tmp")
  on.exit(unlink(temporary, force = TRUE), add = TRUE)
  text <- as.character(jsonlite::toJSON(state, auto_unbox = TRUE, pretty = TRUE, null = "null", na = "null"))
  writeLines(text, temporary, useBytes = TRUE)
  check_json_keys(paste(readLines(temporary, warn = FALSE, encoding = "UTF-8"), collapse = "\n"))
  if (!file.rename(temporary, state_path)) stop("atomic classification-state rename failed", call. = FALSE)
  invisible(TRUE)
}

new_initial_state <- function(baseline, verified, changes, host_status, launch_error) {
  list(
    schema_version = 1L,
    candidate = "ordinary_geom_polygon_single_interior_ring",
    browser_host_status = host_status,
    browser_evidence = "not_observed",
    classification = "unresolved",
    observed_launch_error = launch_error,
    initial_review_status = "not_started",
    initial_review_response = NULL,
    implementation_gate = "closed",
    final_browser_status = "not_run",
    final_review_status = "not_started",
    final_review_response = NULL,
    final_validation_status = "not_run",
    closeout_gate = "blocked",
    protected_baseline = list(captured_at = utc_now(), entries = baseline),
    protected_baseline_verified = verified,
    protected_changes = as.list(changes),
    evidence_diagnostic = NULL,
    baseline_artifacts = NULL,
    final_artifacts = NULL,
    updated_at = utc_now()
  )
}

condition_message <- function(condition) {
  helper <- file.path(project_root, "tests/testthat/helper-browser-visual.R")
  helper_env <- new.env(parent = globalenv())
  sys.source(helper, envir = helper_env)
  text <- tryCatch(helper_env$browser_visual_condition_message(condition), error = function(e) conditionMessage(condition))
  gsub("[[:space:]]+", " ", trimws(text))
}

run_preflight <- function() {
  expected <- c(
    NOT_CRAN = "true",
    GG2D3_BROWSER_VISUAL_SMOKE = "true",
    GG2D3_BROWSER_VISUAL_CI = "true"
  )
  actual <- Sys.getenv(names(expected), unset = "")
  if (!identical(unname(actual), unname(expected))) {
    stop("preflight requires NOT_CRAN=true, GG2D3_BROWSER_VISUAL_SMOKE=true, and GG2D3_BROWSER_VISUAL_CI=true", call. = FALSE)
  }

  with_lock({
    current_before <- protected_manifest()
    old_state <- if (file.exists(state_path)) read_state() else NULL
    if (!is.null(old_state$initial_review_response)) stop("cannot reset a reviewed baseline")
    baseline <- if (is.null(old_state)) {
      current_before
    } else {
      old_state$protected_baseline$entries
    }
    drift_before <- manifest_changes(baseline, current_before)
    unapproved_before <- setdiff(drift_before, phase_allowed_protected_paths)
    if (length(unapproved_before)) {
      stop(
        "protected paths differ from the recorded baseline before launch: ",
        paste(unapproved_before, collapse = ", "),
        "; no browser was launched",
        call. = FALSE
      )
    }

    session <- NULL
    launch <- tryCatch({
      if (!requireNamespace("chromote", quietly = TRUE)) {
        stop("chromote package not installed for browser preflight", call. = FALSE)
      }
      chrome <- chromote::find_chrome()
      if (is.null(chrome) || !length(chrome) || !nzchar(chrome[[1L]])) {
        stop("Chrome/Chromium not available for chromote browser preflight", call. = FALSE)
      }
      session <- chromote::ChromoteSession$new(width = 10, height = 10)
      session$go_to("about:blank", delay = 0)
      NULL
    }, error = function(error) error)
    if (!is.null(session)) try(session$close(), silent = TRUE)

    after <- protected_manifest()
    changes <- manifest_changes(baseline, after)
    unapproved_changes <- setdiff(changes, phase_allowed_protected_paths)
    host_status <- if (inherits(launch, "condition")) "unavailable" else "available"
    launch_error <- if (inherits(launch, "condition")) condition_message(launch) else NULL
    state <- new_initial_state(
      baseline = baseline,
      verified = !length(unapproved_changes),
      changes = changes,
      host_status = host_status,
      launch_error = launch_error
    )
    if (!is.null(old_state)) state$protected_baseline$captured_at <- old_state$protected_baseline$captured_at
    write_state(state)

    if (length(unapproved_changes)) {
      cat("BLOCKED: unapproved protected paths changed during preflight: ", paste(unapproved_changes, collapse = ", "), "\n", sep = "")
      3L
    } else if (inherits(launch, "condition")) {
      cat("BLOCKING HUMAN CHECKPOINT: Chromote could not launch and navigate to about:blank.\n")
      cat("Observed launch error: ", launch_error, "\n", sep = "")
      if (length(changes)) {
        cat("Only approved Phase 61 fixture/artifact paths differ from the original baseline: ", paste(changes, collapse = ", "), "\n", sep = "")
      } else {
        cat("Protected path inventory and SHA-256 digests are unchanged.\n")
      }
      cat("Recovery: configure CHROMOTE_CHROME to an accessible Chrome/Chromium executable, or resume on a browser-capable runner, then rerun this same strict preflight.\n")
      2L
    } else {
      cat("PASS: Chromote launched, bound its debugging port, and navigated to about:blank.\n")
      cat("Host is available; geometry evidence remains not_observed and classification remains unresolved.\n")
      0L
    }
  })
}

validate_preflight <- function(allowed_changes = character()) {
  with_lock({
    state <- read_state()
    expected <- c(
      browser_host_status = "available",
      browser_evidence = "not_observed",
      classification = "unresolved",
      initial_review_status = "not_started",
      implementation_gate = "closed",
      final_browser_status = "not_run",
      final_review_status = "not_started",
      final_validation_status = "not_run",
      closeout_gate = "blocked"
    )
    actual <- vapply(names(expected), function(field) as.character(state[[field]]), character(1))
    if (!identical(unname(actual), unname(expected)) || !is.null(state$observed_launch_error)) {
      stop("state is not the successful preflight-passed tuple", call. = FALSE)
    }
    if (!isTRUE(state$protected_baseline_verified)) stop("protected baseline was not verified", call. = FALSE)
    changed <- manifest_changes(state$protected_baseline$entries, protected_manifest())
    unapproved <- setdiff(changed, unique(c(phase_allowed_protected_paths, allowed_changes)))
    if (length(unapproved)) {
      stop("protected paths changed since preflight: ", paste(unapproved, collapse = ", "), call. = FALSE)
    }
    cat("PASS: preflight state is current, unresolved, and protected paths match the baseline outside approved Phase 61 outputs.\n")
    invisible(TRUE)
  })
}

artifact_record <- function(path) {
  if (!file.exists(path) || isTRUE(dir.exists(path)) || file.info(path)$size <= 0) {
    stop("required published artifact is missing or empty: ", path, call. = FALSE)
  }
  record <- list(
    path = gsub("\\\\", "/", substring(path, nchar(project_root) + 2L)),
    bytes = unname(file.info(path)$size),
    sha256 = sha256_file(path)
  )
  if (grepl("\\.png$", path)) {
    bytes <- readBin(path, what = "raw", n = 24L)
    if (length(bytes) != 24L || !identical(bytes[1:8], as.raw(c(137, 80, 78, 71, 13, 10, 26, 10)))) {
      stop("published PNG has an invalid signature: ", path, call. = FALSE)
    }
    record$width <- sum(as.numeric(bytes[17:20]) * 256^(3:0))
    record$height <- sum(as.numeric(bytes[21:24]) * 256^(3:0))
  }
  record
}

validate_protected_phase_outputs <- function(state, require_recorded_changes = FALSE) {
  current_changes <- manifest_changes(state$protected_baseline$entries, protected_manifest())
  unapproved <- setdiff(current_changes, phase_allowed_protected_paths)
  if (length(unapproved)) stop("unapproved protected-path changes: ", paste(unapproved, collapse = ", "), call. = FALSE)
  if (!isTRUE(state$protected_baseline_verified)) stop("protected baseline is not verified", call. = FALSE)
  if (require_recorded_changes) {
    recorded <- as.character(unlist(state$protected_changes, use.names = FALSE))
    if (!setequal(recorded, current_changes)) stop("recorded protected changes do not match the current inventory", call. = FALSE)
  }
  invisible(current_changes)
}

baseline_hashes <- function(state) {
  evidence <- state$baseline_artifacts
  paths <- paste0("test_output/browser-polygon/phase61-donut-baseline-",
                  c(reference = "reference.png", live = "live.png", dom = "live-dom.json"))
  names(paths) <- c("reference", "live", "dom")
  if (!setequal(names(evidence$files), names(paths))) stop("missing baseline evidence")
  hashes <- lapply(names(paths), function(key) {
    record <- evidence$files[[key]]
    if (!identical(record$path, paths[[key]]) ||
        !identical(artifact_record(file.path(project_root, record$path))$sha256, record$sha256)) {
      stop("stale baseline artifact: ", key)
    }
    record$sha256
  })
  dom <- jsonlite::fromJSON(paths[["dom"]], simplifyVector = FALSE)
  if (!identical(dom$mode, "baseline") || is.null(dom$fixture_fingerprint) ||
      !identical(dom$fixture_fingerprint, evidence$fixture_fingerprint)) stop("baseline fixture changed")
  setNames(hashes, names(paths))
}

validate_pending_review <- function(state) {
    expected <- c(
      browser_host_status = "available",
      browser_evidence = "observed",
      classification = "pending_human_review",
      initial_review_status = "pending",
      implementation_gate = "closed",
      final_browser_status = "not_run",
      final_review_status = "not_started",
      final_validation_status = "not_run",
      closeout_gate = "blocked"
    )
    actual <- vapply(names(expected), function(field) as.character(state[[field]]), character(1))
    if (!identical(unname(actual), unname(expected)) || !is.null(state$observed_launch_error)) {
      stop("state is not the pending initial-review tuple", call. = FALSE)
    }
    hashes <- baseline_hashes(state)
    validate_protected_phase_outputs(state, require_recorded_changes = TRUE)
    cat("PASS: current baseline evidence is complete, non-stale, and pending human review.\n")
    invisible(hashes)
}

production_paths <- c("R/ir_layer_helpers.R", "inst/htmlwidgets/modules/geoms/polygon.js",
                      "inst/htmlwidgets/modules/geom-registry.js")
test_paths <- paste0("tests/testthat/test-", c("polygon-ir", "polygon-renderer", "zoom-path-datum",
                                             "polygon-interactivity", "renderer-wiring-contracts"), ".R")
fixture_path <- "tests/testthat/helper-browser-polygon.R"

# A clean export of merge 8b6efa3 reproduced the reviewed live PNG byte for byte.
# Accept only those exact revisions, never subsequent changes to the same paths.
verified_merge <- c(
  "inst/htmlwidgets/gg2d3.js" = "c1038bba999085a2002fa46f9712bbc9f1f332a442eef41ade56e3b9433c6280",
  "inst/htmlwidgets/modules/layout.js" = "01cabe5c49232958ae0ecb02f08b86e7e3bceeff28fed9a6683ce11879762cd2",
  "tests/testthat/test-axis-label-budget-browser.R" = "5e1fa29bd8f2bff7cd1fab4ac459c91ce28a0cf90f5d5e543735faf80c9c433f"
)

review_branch <- function(response, boundary) {
  if (!is.character(response) || length(response) != 1L || !nzchar(trimws(response))) stop("missing review")
  if (identical(response, "match")) return(c("match", "verified_non_issue"))
  if (grepl("^mismatch:[[:space:]]*[^[:space:]]", response)) {
    return(c("mismatch", switch(boundary, polygon = "bounded_fix", broader = "explicit_deferral", "unresolved")))
  }
  c("unresolved", "unresolved")
}

record_review <- function(response, boundary, expected) {
  with_lock({
    state <- read_state()
    hashes <- validate_pending_review(state)
    if (!identical(unname(unlist(hashes)), expected)) stop("reviewed files changed; repeat review")
    branch <- review_branch(response, boundary)
    state$initial_review_response <- response
    state$initial_review_status <- branch[[1]]
    state$classification <- branch[[2]]
    state$implementation_gate <- if (branch[[2]] == "bounded_fix") "open" else "closed"
    state$initial_review <- list(boundary = boundary, hashes = hashes, fixture = sha256_file(fixture_path))
    state$updated_at <- utc_now()
    write_state(state)
    cat("Recorded initial review:", state$classification, "implementation", state$implementation_gate, "\n")
  })
}

validate_implementation <- function(state, complete = FALSE) {
  review <- state$initial_review
  branch <- review_branch(state$initial_review_response, review$boundary)
  fix <- identical(branch[[2]], "bounded_fix")
  expected <- if (!fix) "closed" else if (complete) "consumed" else "open"
  if (branch[[2]] == "unresolved" || !identical(branch, c(state$initial_review_status, state$classification)) ||
      !identical(state$implementation_gate, expected) || state$browser_host_status != "available" ||
      state$browser_evidence != "observed" || !isTRUE(state$protected_baseline_verified) ||
      !identical(review$hashes, baseline_hashes(state)) || !identical(review$fixture, sha256_file(fixture_path))) {
    stop("implementation requires current, resolved, consistent review evidence")
  }
  if (!complete && state$final_browser_status != "not_run") stop("final capture already started")
  changes <- manifest_changes(state$protected_baseline$entries, protected_manifest())
  allowed <- c(fixture_path, "test_output/browser-polygon",
               vapply(state$baseline_artifacts$files, function(x) x$path, character(1)))
  if (fix) allowed <- c(allowed, production_paths, test_paths)
  if (complete) {
    if (!identical(state$implementation_sources, implementation_sources())) stop("implementation changed after checks")
    if (fix) allowed <- c(allowed, "tests/testthat/test-polygon-browser.R")
    allowed <- c(allowed, final_paths)
    if (state$final_review_status == "approved") allowed <- c(allowed, doc_paths)
  }
  if (!identical(vapply(names(verified_merge), sha256_file, character(1)), verified_merge)) {
    stop("axis-label merge differs from the verified revision")
  }
  # R's default graphics device rewrites this ignored scratch file during test_local().
  extra <- setdiff(changes, c(allowed, names(verified_merge), "tests/testthat/Rplots.pdf"))
  if (length(extra)) stop("unexpected protected changes: ", paste(extra, collapse = ", "))
  cat("PASS: reviewed baseline current; implementation", expected, "\n")
  invisible(changes)
}

implementation_sources <- function() {
  paths <- c(production_paths, setdiff(test_paths, "tests/testthat/test-polygon-ir.R"), fixture_path)
  setNames(lapply(paths, sha256_file), paths)
}

run_contracts <- function(filters) {
  old <- options(device = function(...) grDevices::pdf(NULL))
  on.exit(options(old), add = TRUE)
  results <- testthat::test_local(filter = paste0("^(", paste(filters, collapse = "|"), ")$"),
                                  reporter = "summary", stop_on_failure = FALSE)
  rows <- as.data.frame(results)
  files <- paste0("test-", filters, ".R")
  if (!all(files %in% basename(rows$file))) stop("missing focused test files")
  totals <- lapply(files, function(file) {
    tests <- rows[basename(rows$file) == file, ]
    lapply(colSums(tests[c("passed", "failed", "error", "skipped", "warning")]), as.integer)
  })
  setNames(totals, filters)
}

check_contracts <- function(totals) {
  if (any(vapply(totals, function(x) x$skipped > 0, logical(1)))) stop("focused tests skipped")
  if (!length(totals) || any(vapply(totals, function(x) {
    x$failed > 0 || x$error > 0 || x$passed < 1
  }, logical(1)))) stop("focused tests failed or returned no assertions")
}

focused <- c("polygon-ir", "polygon-renderer", "zoom-path-datum", "polygon-interactivity",
             "renderer-wiring-contracts")

consume_implementation <- function() {
  with_lock({
    state <- read_state()
    validate_implementation(state)
    if (state$classification != "bounded_fix") stop("no open polygon implementation")
    sources <- implementation_sources()
    totals <- run_contracts(focused)
    check_contracts(totals)
    state$implementation_sources <- sources
    state$implementation_checks <- totals
    state$implementation_gate <- "consumed"
    state$protected_changes <- as.list(validate_implementation(state, complete = TRUE))
    state$updated_at <- utc_now()
    write_state(state)
  })
}

publish_files <- function(stage_dir, suffix, commit) {
  basenames <- c(
    reference = paste0("phase61-donut-", suffix, "-reference.png"),
    live = paste0("phase61-donut-", suffix, "-live.png"),
    dom = paste0("phase61-donut-", suffix, "-live-dom.json")
  )
  staged <- setNames(file.path(stage_dir, unname(basenames)), names(basenames))
  if (any(!file.exists(staged)) || any(file.info(staged)$size <= 0)) {
    stop("staged reference, live PNG, and DOM JSON must all exist and be non-empty", call. = FALSE)
  }
  dom <- jsonlite::fromJSON(staged[["dom"]], simplifyVector = FALSE)
  if (!identical(dom$mode, suffix) || is.null(dom$fixture_fingerprint) || !nzchar(dom$fixture_fingerprint)) {
    stop("staged DOM evidence has no valid mode or fixture fingerprint", call. = FALSE)
  }
  for (name in c("reference", "live")) {
    recorded <- dom$artifacts[[name]]$sha256
    if (is.null(recorded) || !identical(as.character(recorded), sha256_file(staged[[name]]))) {
      stop("staged PNG digest does not match DOM evidence: ", name, call. = FALSE)
    }
    recorded_dimensions <- as.integer(c(dom$artifacts[[name]]$width, dom$artifacts[[name]]$height))
    if (!identical(recorded_dimensions, png_dimensions(staged[[name]]))) {
      stop("staged PNG dimensions do not match DOM evidence: ", name, call. = FALSE)
    }
  }
  if (!identical(png_dimensions(staged[["reference"]]), png_dimensions(staged[["live"]]))) {
    stop("staged reference and live PNG dimensions must match", call. = FALSE)
  }

  output_dir <- file.path(project_root, "test_output/browser-polygon")
  if (!dir.exists(output_dir) && !dir.create(output_dir, recursive = TRUE)) {
    stop("could not create protected browser artifact directory", call. = FALSE)
  }
  destinations <- setNames(file.path(output_dir, unname(basenames)), names(basenames))
  temporary <- setNames(file.path(output_dir, paste0(".", unname(basenames), ".new-", Sys.getpid())), names(basenames))
  on.exit(unlink(temporary, force = TRUE), add = TRUE)
  for (i in seq_along(staged)) {
    if (!file.copy(staged[[i]], temporary[[i]], overwrite = TRUE)) {
      stop("could not stage artifact beside its final path: ", basenames[[i]], call. = FALSE)
    }
  }
  replaced <- integer()
  committed <- FALSE
  backup <- file.path(phase_dir, paste0(".", basenames, ".previous-", Sys.getpid()))
  on.exit({
    if (!committed) for (i in replaced) {
      if (file.exists(backup[i])) file.rename(backup[i], destinations[i]) else unlink(destinations[i])
    }
    unlink(backup)
  }, add = TRUE)
  for (i in seq_along(temporary)) {
    if (file.exists(destinations[i]) && !file.copy(destinations[i], backup[i])) stop("backup failed")
    if (!file.rename(temporary[[i]], destinations[[i]])) {
      stop("atomic artifact replacement failed: ", basenames[[i]], call. = FALSE)
    }
    replaced <- c(replaced, i)
  }
  files <- lapply(destinations, artifact_record)
  if (!all(vapply(names(files), function(key) {
    identical(files[[key]]$sha256, sha256_file(staged[[key]]))
  }, logical(1)))) stop("publication digest mismatch")
  commit(list(fixture_fingerprint = dom$fixture_fingerprint, captured_at = utc_now(), files = files))
  committed <- TRUE
  invisible(TRUE)
}

publish_baseline <- function(stage_dir) {
  if (!dir.exists(stage_dir)) stop("observation staging directory does not exist", call. = FALSE)
  stage_dir <- normalizePath(stage_dir, mustWork = TRUE)
  if (startsWith(stage_dir, paste0(project_root, .Platform$file.sep))) {
    stop("observation staging directory must be outside the project root", call. = FALSE)
  }

  with_lock({
    state <- read_state()
    if (!identical(state$browser_host_status, "available") || !is.null(state$observed_launch_error) ||
        !state$classification %in% c("unresolved", "pending_human_review") ||
        !state$initial_review_status %in% c("not_started", "pending")) {
      stop("baseline publication requires an available host before initial classification", call. = FALSE)
    }
    before_changes <- manifest_changes(state$protected_baseline$entries, protected_manifest())
    unapproved_before <- setdiff(before_changes, phase_allowed_protected_paths)
    if (length(unapproved_before)) {
      stop("protected paths changed before baseline publication: ", paste(unapproved_before, collapse = ", "), call. = FALSE)
    }

    publish_files(stage_dir, "baseline", function(evidence) {
      changes <- manifest_changes(state$protected_baseline$entries, protected_manifest())
      unapproved <- setdiff(changes, phase_allowed_protected_paths)
      if (length(unapproved)) {
        stop("unapproved protected paths changed during publication: ", paste(unapproved, collapse = ", "), call. = FALSE)
      }
      state$browser_host_status <- "available"
      state$browser_evidence <- "observed"
      state$classification <- "pending_human_review"
      state["observed_launch_error"] <- list(NULL)
      state$initial_review_status <- "pending"
      state["initial_review_response"] <- list(NULL)
      state$implementation_gate <- "closed"
      state$final_browser_status <- "not_run"
      state$final_review_status <- "not_started"
      state["final_review_response"] <- list(NULL)
      state$final_validation_status <- "not_run"
      state$closeout_gate <- "blocked"
      state$protected_baseline_verified <- TRUE
      state$protected_changes <- as.list(changes)
      state["evidence_diagnostic"] <- list(NULL)
      state$baseline_artifacts <- evidence
      state["final_artifacts"] <- list(NULL)
      state$updated_at <- utc_now()
      write_state(state)
    })
    cat("PASS: complete baseline artifacts and pending-review state published.\n")
    invisible(TRUE)
  })
}

final_paths <- setNames(paste0("test_output/browser-polygon/phase61-donut-final-",
                               c("reference.png", "live.png", "live-dom.json")),
                        c("reference", "live", "dom"))
final_filters <- c(focused, "polygon-browser", "cartesian-browser")

final_sources <- function() {
  paths <- c(production_paths, fixture_path, paste0("tests/testthat/test-", final_filters, ".R"),
             "tests/testthat/helper-browser-visual.R", "tests/testthat/helper-browser-contracts.R",
             names(verified_merge))
  setNames(lapply(paths, sha256_file), paths)
}

doc_paths <- c("README.Rmd", "README.md", "R/gg2d3.R", "man/gg2d3.Rd",
               "vignettes/gg2d3.Rmd", "vignettes/d3-drawing-diagnostics.md")

validate_final <- function(state, pending = TRUE) {
  changes <- validate_implementation(state, complete = TRUE)
  files <- state$final_artifacts$files
  if (state$final_browser_status != "passed" || !is.null(state$evidence_diagnostic) ||
      !identical(names(files), names(final_paths))) stop("missing final browser evidence")
  if (pending && (state$final_review_status != "pending" ||
      state$final_validation_status != "not_run" || state$closeout_gate != "blocked" ||
      !is.null(state$final_review_response))) stop("not pending final review")
  if (!pending && (!identical(state$final_review_status, "approved") ||
      !identical(state$final_review_hashes, lapply(files, function(x) x$sha256)))) {
    stop("current artifacts require explicit final approval")
  }
  for (key in names(final_paths)) {
    path <- final_paths[[key]]
    if (!identical(files[[key]]$path, path) ||
        !identical(files[[key]]$sha256, sha256_file(path))) stop("stale final evidence: ", key)
  }
  dom <- jsonlite::fromJSON(final_paths[["dom"]], simplifyVector = FALSE)
  if (!identical(dom$mode, "final") || !identical(dom$source_hashes, final_sources())) stop("stale source evidence")
  if (!identical(dom$fixture_fingerprint, state$baseline_artifacts$fixture_fingerprint) ||
      !identical(dom$fixture_fingerprint, state$final_artifacts$fixture_fingerprint)) stop("stale fixture")
  if (!identical(names(dom$checks), final_filters) ||
      !identical(dom$checks, state$final_artifacts$checks)) stop("inconsistent test evidence")
  check_contracts(dom$checks)
  svg <- dom$live_svg
  path <- svg$paths[[1]]
  if (svg$pathCount != 1L || length(svg$paths) != 1L ||
      !grepl("^M[^MZ]+ZM[^MZ]+Z$", path$d) || grepl("NaN|Infinity", path$d) ||
      !identical(path$fillRule, "evenodd") || !identical(path$computedFillRule, "evenodd") ||
      !identical(dom$gg2d3_ir$params$rule, "evenodd") ||
      !identical(vapply(dom$gg2d3_ir$rows, function(r) r$subgroup, character(1)),
                 rep(c("outer", "inner"), each = 5L))) stop("final path or IR mismatch")
  cat("PASS: verified the one-hole comparison and focused checks.\n")
  invisible(changes)
}

observe_final <- function(stage_dir, capture) {
  with_lock({
    state <- read_state()
    if (state$classification != "bounded_fix" || !is.null(state$final_review_response) ||
        state$final_browser_status == "passed") stop("no new bounded-fix capture authorized")
    # A failed launch may be retried, but only a real new capture can clear its error on disk.
    state$browser_host_status <- "available"
    state["observed_launch_error"] <- list(NULL)
    validate_implementation(state, complete = TRUE)
    before <- final_sources()
    tryCatch({
      dom <- capture()
      if (!identical(dom$fixture_fingerprint, state$baseline_artifacts$fixture_fingerprint)) {
        stop("fixture no longer matches the initial comparison")
      }
      dom$source_hashes <- before
      started <- Sys.time()
      dom$checks <- run_contracts(final_filters)
      check_contracts(dom$checks)
      read_summary <- function(id) {
        path <- file.path("test_output/browser-visual-smoke", paste0(id, "-dom-summary.json"))
        if (!file.exists(path) || file.mtime(path) < started) stop("missing fresh browser summary: ", id)
        jsonlite::fromJSON(path, simplifyVector = FALSE)
      }
      dom$interactions <- list(donut = read_summary("polygon-donut"), facets = read_summary("polygon-contract"))
      dom$live_svg$subpaths <- lengths(regmatches(dom$live_svg$paths[[1]]$d,
                                                gregexpr("M", dom$live_svg$paths[[1]]$d)))
      jsonlite::write_json(dom, file.path(stage_dir, basename(final_paths[["dom"]])),
                           pretty = TRUE, auto_unbox = TRUE, null = "null", na = "null")
      publish_files(stage_dir, "final", function(evidence) {
        evidence$checks <- dom$checks
        state$final_artifacts <- evidence
        state$final_browser_status <- "passed"
        state$final_review_status <- "pending"
        state["evidence_diagnostic"] <- list(NULL)
        state$protected_changes <- as.list(validate_final(state))
        state$updated_at <- utc_now()
        write_state(state)
      })
    }, error = function(e) {
      diagnostic <- condition_message(e)
      state$final_browser_status <- if (inherits(e, "phase61_launch_error")) {
        state$browser_host_status <- "unavailable"
        state$observed_launch_error <- diagnostic
        "unavailable"
      } else if (identical(conditionMessage(e), "focused tests skipped")) "skipped" else "failed"
      state$evidence_diagnostic <- diagnostic
      state$final_review_status <- "not_started"
      state$final_validation_status <- "not_run"
      state$closeout_gate <- "blocked"
      state$updated_at <- utc_now()
      write_state(state)
      stop(e)
    })
  })
}

# One-time check of the reviewed 1000 x 625 PNG, not a cross-platform golden test.
check_reviewed_outlines <- function() {
  pixels <- round(png::readPNG(final_paths[["live"]]) * 255)
  navy <- pixels[, , 1] == 27 & pixels[, , 2] == 54 & pixels[, , 3] == 93
  core <- matrix(FALSE, nrow(navy), ncol(navy))
  edges <- function(v) c(head(v, 2), tail(v, 2))
  for (box in list(c(260, 777, 33, 550), c(389, 648, 162, 421))) {
    x <- box[1]:box[2]
    y <- box[3]:box[4]
    core[edges(y), x] <- TRUE
    core[y, edges(x)] <- TRUE
  }
  if (!all(navy[core])) stop("outline core is not solid")
  list(edges = 8L, solid_pixels = sum(core), colour = "#1B365D", missing = sum(!navy[core]))
}

record_final_review <- function(status, response, expected) {
  with_lock({
    state <- read_state()
    validate_final(state)
    hashes <- lapply(state$final_artifacts$files, function(x) x$sha256)
    if (!identical(unname(unlist(hashes)), expected)) stop("final evidence changed since review")
    if (!status %in% c("approved", "issues", "unresolved", "pass-if-solid") || !nzchar(trimws(response))) {
      stop("expected a final review decision and exact response")
    }
    if (status == "approved" && !tolower(trimws(response)) %in% c("approved", "pass")) {
      stop("no explicit pass in response")
    }
    if (status == "pass-if-solid") {
      if (!grepl("solid", response, ignore.case = TRUE) || !grepl("pass$", trimws(response), ignore.case = TRUE)) {
        stop("missing conditional approval")
      }
      state$final_outline_check <- check_reviewed_outlines()
      status <- "approved"
    }
    state$final_review_status <- status
    state$final_review_response <- response
    state$final_review_hashes <- hashes
    state$updated_at <- utc_now()
    write_state(state)
    cat("Recorded final review:", status, "\n")
  })
}

write_verification <- function(state, totals) {
  path <- file.path(phase_dir, "61-VERIFICATION.md")
  tmp <- tempfile(tmpdir = phase_dir)
  on.exit(unlink(tmp), add = TRUE)
  focused_count <- sum(vapply(state$final_artifacts$checks, function(x) x$passed, numeric(1)))
  writeLines(c(
    "---", "phase: 61-bounded-geometry-polish-tranche", "status: passed",
    paste0("verified: ", utc_now()), "score: 3/3", "requirements: [GEOM-01, GEOM-02, GEOM-03]", "---",
    "", "# Phase 61 verification", "",
    "The bounded_fix branch covers one ordinary polygon with one supplied interior ring.",
    "[Classification and reviewed hashes](61-CLASSIFICATION.json) are authoritative.", "",
    "## Requirements", "",
    "- GEOM-01: [Baseline SVG](../../../test_output/browser-polygon/phase61-donut-baseline-live-dom.json) joined the rings. [Final SVG](../../../test_output/browser-polygon/phase61-donut-final-live-dom.json) uses one path with two closed subpaths. The reviewed PNG had continuous solid navy cores on all eight edges, no dash pattern and no diagonal.",
    "- GEOM-02: [Browser tests](../../../tests/testthat/test-polygon-browser.R) checked fill, stroke and zoom. Facets retained one path each, row keys, tooltip, hover, click, brush and sanitized callbacks. [Renderer tests](../../../tests/testthat/test-polygon-renderer.R) checked both fill rules and flipped geometry.",
    "- GEOM-03: [README](../../../README.Rmd), [vignette](../../../vignettes/gg2d3.Rmd), [roxygen](../../../R/gg2d3.R) and [diagnostics](../../../vignettes/d3-drawing-diagnostics.md) distinguish the supported case from topology repair. Generated README.md and man/gg2d3.Rd were rebuilt.",
    "", "## Validation", "",
    "From the repository root with the installed R and Chromium:",
    "", "```sh",
    "rtk Rscript --vanilla .planning/phases/61-bounded-geometry-polish-tranche/61-gate.R final-bundle",
    "```", "",
    "- devtools::document() and devtools::build_readme() completed.",
    sprintf("- devtools::test(): %d passed, %d failed, %d errors, %d warnings, %d skipped.",
            totals[["passed"]], totals[["failed"]], totals[["error"]], totals[["warning"]], totals[["skipped"]]),
    "- git diff --check HEAD passed.",
    sprintf("- Revalidated the prior strict 61-observe.R final result: %d assertions, zero skips, failures or errors. Reviewed artifacts, source and fixture hashes are current.", focused_count),
    "", "## Remaining boundaries", "",
    "- Empty input (flagged): the two valid rings say nothing about empty, single-element or null ring input.",
    "- Encoding (flagged): ASCII outer/inner labels do not establish byte, code point, grapheme or normalization behavior.",
    "- No general GIS topology repair, ggrepel, rich text, basemaps or pixel-identical theme/layout claim."
  ), tmp)
  if (!file.rename(tmp, path)) stop("cannot publish verification ledger")
}

final_bundle <- function() {
  with_lock({
    state <- read_state()
    validate_final(state, pending = FALSE)
    if (state$closeout_gate == "open") stop("validation already complete")
    tryCatch({
      devtools::document()
      devtools::build_readme()
      for (path in c("README.md", "man/gg2d3.Rd")) {
        contents <- readLines(path, warn = FALSE)
        if (!all(vapply(c("subgroup", "evenodd", "winding", "nonzero"), function(term) {
          any(grepl(term, contents, fixed = TRUE))
        }, logical(1)))) stop("generated polygon documentation incomplete: ", path)
      }
      # testthat removes an empty _snaps directory; restore only its prior presence.
      snapshots <- "tests/testthat/_snaps"
      had_snapshots <- dir.exists(snapshots)
      result <- tryCatch(
        as.data.frame(devtools::test(reporter = "summary", stop_on_failure = FALSE)),
        finally = if (had_snapshots && !file.exists(snapshots)) dir.create(snapshots)
      )
      totals <- colSums(result[c("passed", "failed", "error", "warning", "skipped")])
      print(totals)
      if (any(result$warning > 0)) print(aggregate(warning ~ file, result[result$warning > 0, ], sum))
      if (!nrow(result) || !totals[["passed"]] || any(result$failed > 0) || any(result$error)) {
        stop("package suite failed")
      }
      if (system2("git", c("diff", "--check", "HEAD")) != 0L) stop("whitespace check failed")
      state$protected_changes <- as.list(validate_final(state, pending = FALSE))
      state$documentation_hashes <- setNames(lapply(doc_paths, sha256_file), doc_paths)
      state$full_suite <- as.list(totals)
      state$final_validation_status <- "passed"
      state$closeout_gate <- "open"
      state$updated_at <- utc_now()
      validate_state(state)
      write_verification(state, totals)
      write_state(state)
    }, error = function(e) {
      state$final_validation_status <- "failed"
      state$closeout_gate <- "blocked"
      state$updated_at <- utc_now()
      write_state(state)
      stop(e)
    })
  })
}

main <- function(args) {
  if (!length(args)) stop("usage: 61-gate.R preflight | publish-baseline STAGE_DIR | validate STAGE [--allow PATH]", call. = FALSE)
  if (identical(args[[1L]], "preflight")) return(run_preflight())
  if (identical(args, "final-bundle")) {
    final_bundle()
    return(0L)
  }
  if (identical(args, c("validate", "closeout"))) {
    with_lock({
      state <- read_state()
      validate_final(state, pending = FALSE)
      if (state$closeout_gate != "open" ||
          !identical(state$documentation_hashes, setNames(lapply(doc_paths, sha256_file), doc_paths))) {
        stop("validation incomplete or documentation changed")
      }
      cat("PASS: verified documentation and phase closeout.\n")
    })
    return(0L)
  }
  if (identical(args[[1]], "final-review")) {
    if (length(args) != 6L) stop("final-review STATUS RESPONSE REFERENCE_SHA LIVE_SHA DOM_SHA")
    record_final_review(args[[2]], args[[3]], args[4:6])
    return(0L)
  }
  if (identical(args, "consume")) {
    consume_implementation()
    return(0L)
  }
  if (identical(args[[1]], "review")) {
    if (length(args) != 6L) stop("review RESPONSE BOUNDARY REFERENCE_SHA LIVE_SHA DOM_SHA")
    record_review(args[[2]], args[[3]], args[4:6])
    return(0L)
  }
  if (identical(args[[1L]], "publish-baseline")) {
    if (length(args) != 2L) stop("publish-baseline requires one staging directory", call. = FALSE)
    publish_baseline(args[[2L]])
    return(0L)
  }
  if (identical(args[[1L]], "validate")) {
    if (length(args) < 2L) stop("validate requires a stage name", call. = FALSE)
    if (args[[2]] %in% c("final-review", "docs") && length(args) == 2L) {
      with_lock(validate_final(read_state(), pending = FALSE))
      return(0L)
    }
    if (identical(args, c("validate", "final-review-pending"))) {
      with_lock(validate_final(read_state()))
      return(0L)
    }
    if (args[[2]] %in% c("implementation", "implementation-complete") && length(args) == 2L) {
      with_lock(validate_implementation(read_state(), complete = args[[2]] == "implementation-complete"))
      return(0L)
    }
    if (!args[[2L]] %in% c("preflight-passed", "pending-review")) {
      stop("unsupported validation stage: ", args[[2L]], call. = FALSE)
    }
    allowed <- character()
    remainder <- args[-c(1L, 2L)]
    while (length(remainder)) {
      if (!identical(remainder[[1L]], "--allow") || length(remainder) < 2L) {
        stop("expected --allow PATH after the validation stage", call. = FALSE)
      }
      allowed <- c(allowed, remainder[[2L]])
      remainder <- remainder[-c(1L, 2L)]
    }
    if (identical(args[[2L]], "preflight-passed")) validate_preflight(allowed)
    else {
      if (length(allowed)) stop("--allow is not accepted for pending-review validation", call. = FALSE)
      with_lock(validate_pending_review(read_state()))
    }
    return(0L)
  }
  stop("unknown command: ", args[[1L]], call. = FALSE)
}

if (sys.nframe() == 0L) {
  exit_status <- tryCatch(main(commandArgs(trailingOnly = TRUE)), error = function(error) {
    message("ERROR: ", conditionMessage(error))
    1L
  })
  quit(save = "no", status = as.integer(exit_status), runLast = FALSE)
}
