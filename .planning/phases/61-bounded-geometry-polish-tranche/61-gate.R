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
    baseline <- if (is.null(old_state)) {
      current_before
    } else {
      old_state$protected_baseline$entries
    }
    drift_before <- manifest_changes(baseline, current_before)
    if (length(drift_before)) {
      stop(
        "protected paths differ from the recorded baseline before launch: ",
        paste(drift_before, collapse = ", "),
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
    host_status <- if (inherits(launch, "condition")) "unavailable" else "available"
    launch_error <- if (inherits(launch, "condition")) condition_message(launch) else NULL
    state <- new_initial_state(
      baseline = baseline,
      verified = !length(changes),
      changes = changes,
      host_status = host_status,
      launch_error = launch_error
    )
    if (!is.null(old_state)) state$protected_baseline$captured_at <- old_state$protected_baseline$captured_at
    write_state(state)

    if (length(changes)) {
      cat("BLOCKED: protected paths changed during preflight: ", paste(changes, collapse = ", "), "\n", sep = "")
      3L
    } else if (inherits(launch, "condition")) {
      cat("BLOCKING HUMAN CHECKPOINT: Chromote could not launch and navigate to about:blank.\n")
      cat("Observed launch error: ", launch_error, "\n", sep = "")
      cat("Protected path inventory and SHA-256 digests are unchanged.\n")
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
    unapproved <- setdiff(changed, allowed_changes)
    if (length(unapproved)) {
      stop("protected paths changed since preflight: ", paste(unapproved, collapse = ", "), call. = FALSE)
    }
    cat("PASS: preflight state is current, unresolved, and protected paths match the baseline.\n")
    invisible(TRUE)
  })
}

main <- function(args) {
  if (!length(args)) stop("usage: 61-gate.R preflight | validate preflight-passed [--allow PATH]", call. = FALSE)
  if (identical(args[[1L]], "preflight")) return(run_preflight())
  if (identical(args[[1L]], "validate")) {
    if (length(args) < 2L) stop("validate requires a stage name", call. = FALSE)
    if (!identical(args[[2L]], "preflight-passed")) {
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
    validate_preflight(allowed)
    return(0L)
  }
  stop("unknown command: ", args[[1L]], call. = FALSE)
}

exit_status <- tryCatch(main(commandArgs(trailingOnly = TRUE)), error = function(error) {
  message("ERROR: ", conditionMessage(error))
  1L
})
quit(save = "no", status = as.integer(exit_status), runLast = FALSE)
