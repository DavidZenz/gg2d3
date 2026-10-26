`%||%` <- function(x, y) if (is.null(x)) y else x

browser_visual_artifact_dir <- function() {
  out_dir <- file.path(.test_output_dir(), "browser-visual-smoke")
  dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
  out_dir
}

browser_visual_fixture_id <- function(id) {
  clean <- gsub("[^A-Za-z0-9_-]+", "-", as.character(id))
  clean <- gsub("^-+|-+$", "", clean)
  if (!nzchar(clean)) {
    stop("Browser visual fixture id is empty after sanitization.", call. = FALSE)
  }
  clean
}

browser_visual_paths <- function(id) {
  clean <- browser_visual_fixture_id(id)
  prefix <- file.path(browser_visual_artifact_dir(), clean)
  list(
    html = paste0(prefix, ".html"),
    png = paste0(prefix, ".png"),
    dom_summary = paste0(prefix, "-dom-summary.json"),
    browser_log = paste0(prefix, "-browser-log.json")
  )
}

browser_visual_file_url <- function(path) {
  paste0("file://", normalizePath(path, winslash = "/", mustWork = TRUE))
}

browser_visual_require_opt_in <- function() {
  testthat::skip_if_not(
    identical(Sys.getenv("GG2D3_BROWSER_VISUAL_SMOKE"), "true"),
    "Set GG2D3_BROWSER_VISUAL_SMOKE=true to generate browser visual smoke artifacts"
  )
}

browser_visual_ci_mode <- function() {
  identical(Sys.getenv("GG2D3_BROWSER_VISUAL_CI"), "true")
}

browser_visual_skip_or_fail <- function(message) {
  if (browser_visual_ci_mode()) {
    stop(message, call. = FALSE)
  }
  testthat::skip(message)
}

browser_visual_condition_message <- function(condition) {
  if (!inherits(condition, "condition")) {
    return(as.character(condition))
  }

  messages <- character()
  current <- condition
  while (inherits(current, "condition")) {
    message <- current$message %||% conditionMessage(current)
    message <- gsub("[[:space:]]+", " ", message)
    if (nzchar(message)) {
      messages <- c(messages, message)
    }
    current <- current$parent
  }

  paste(messages, collapse = " Caused by: ")
}

skip_browser_visual_smoke <- function() {
  browser_visual_require_opt_in()
  testthat::skip_on_cran()

  if (!requireNamespace("chromote", quietly = TRUE)) {
    browser_visual_skip_or_fail("chromote package not installed for browser visual smoke tests")
  }
  if (utils::packageVersion("chromote") < "0.5.1") {
    browser_visual_skip_or_fail("chromote package version must be at least 0.5.1 for browser visual smoke tests")
  }

  chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
  if (is.null(chrome) || !nzchar(chrome)) {
    browser_visual_skip_or_fail("Chrome/Chromium not available for chromote browser visual smoke tests")
  }

  launch <- tryCatch(
    {
      session <- chromote::ChromoteSession$new(width = 10, height = 10)
      on.exit(session$close(), add = TRUE)
      TRUE
    },
    error = function(e) e
  )
  launch_message <- if (inherits(launch, "condition")) {
    browser_visual_condition_message(launch)
  } else {
    as.character(launch)
  }
  if (!isTRUE(launch)) {
    browser_visual_skip_or_fail(paste("chromote session launch unavailable:", launch_message))
  }

  invisible(TRUE)
}

.browser_visual_event <- function(...) {
  args <- list(...)
  if (length(args) == 1 && is.list(args[[1]])) args[[1]] else args
}

.browser_visual_console_text <- function(event) {
  values <- event$args %||% list()
  text <- vapply(values, function(value) {
    if (!is.null(value$value)) return(as.character(value$value))
    if (!is.null(value$description)) return(as.character(value$description))
    if (!is.null(value$type)) return(as.character(value$type))
    ""
  }, character(1))
  paste(text[nzchar(text)], collapse = " ")
}

browser_visual_console_collector <- function(session) {
  logs <- new.env(parent = emptyenv())
  logs$entries <- list()

  append_log <- function(entry) {
    logs$entries[[length(logs$entries) + 1L]] <- entry
  }

  # Enable Runtime domain and wait for acknowledgement before subscribing to
  # events. Without wait_ = TRUE, events that fire during early page navigation
  # may be dispatched before the enable acknowledgement completes (chromote uses
  # an async WebSocket), causing early console output to be silently dropped.
  session$Runtime$enable(wait_ = TRUE)
  session$Runtime$consoleAPICalled(
    callback_ = function(...) {
      event <- .browser_visual_event(...)
      append_log(list(
        source = "Runtime.consoleAPICalled",
        type = event$type %||% "log",
        message = .browser_visual_console_text(event),
        timestamp = event$timestamp %||% NA
      ))
    },
    wait_ = FALSE
  )
  session$Runtime$exceptionThrown(
    callback_ = function(...) {
      event <- .browser_visual_event(...)
      details <- event$exceptionDetails %||% list()
      append_log(list(
        source = "Runtime.exceptionThrown",
        type = "exception",
        message = details$text %||% "JavaScript exception thrown",
        lineNumber = details$lineNumber %||% NA,
        columnNumber = details$columnNumber %||% NA
      ))
    },
    wait_ = FALSE
  )

  function() logs$entries
}

browser_visual_logs <- function(logs) {
  if (is.function(logs)) return(logs())
  if (is.environment(logs) && exists("entries", logs, inherits = FALSE)) {
    return(logs$entries)
  }
  logs %||% list()
}

assert_no_browser_visual_errors <- function(logs) {
  entries <- browser_visual_logs(logs)
  if (length(entries) == 0) return(invisible(TRUE))

  is_error <- vapply(entries, function(entry) {
    identical(entry$source, "Runtime.exceptionThrown") ||
      identical(entry$type, "exception") ||
      identical(entry$type, "error") ||
      identical(entry$type, "assert")
  }, logical(1))

  if (any(is_error)) {
    messages <- vapply(entries[is_error], function(entry) {
      paste(entry$source %||% "browser", entry$type %||% "error", entry$message %||% "", sep = ": ")
    }, character(1))
    testthat::fail(paste(c("Browser errors were captured:", messages), collapse = "\n"))
  }

  invisible(TRUE)
}
