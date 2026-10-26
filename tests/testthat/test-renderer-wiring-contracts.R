read_module <- function(path) {
  installed_path <- system.file(sub("^inst/", "", path), package = "gg2d3")
  candidates <- c(path, file.path("..", "..", path), installed_path)
  resolved <- candidates[nzchar(candidates) & file.exists(candidates)][1]
  if (is.na(resolved)) {
    stop("Cannot find module: ", path, call. = FALSE)
  }
  paste(readLines(resolved, warn = FALSE), collapse = "\n")
}

extract_js_strings <- function(text) {
  matches <- gregexpr("'([^']+)'|\"([^\"]+)\"", text, perl = TRUE)[[1]]
  if (identical(matches, -1L)) {
    return(character())
  }
  raw <- regmatches(text, list(matches))[[1]]
  sub("^[\"'](.*)[\"']$", "\\1", raw)
}

extract_contract_entries <- function(contract_js) {
  lines <- strsplit(contract_js, "\n", fixed = TRUE)[[1]]
  starts <- grep("^    \\{\\s*$", lines)
  starts <- starts[vapply(starts, function(i) {
    i < length(lines) && grepl("^      geom: ", lines[[i + 1]])
  }, logical(1))]
  ends <- c(starts[-1] - 1L, grep("^  \\];\\s*$", lines)[1] - 1L)
  Map(function(start, end) paste(lines[start:end], collapse = "\n"), starts, ends)
}

contract_aliases <- function(contract_js) {
  entries <- extract_contract_entries(contract_js)
  unlist(lapply(entries, function(entry) {
    aliases_start <- regexpr("aliases:", entry, fixed = TRUE)[[1]]
    module_start <- regexpr("module:", entry, fixed = TRUE)[[1]]
    expect_true(aliases_start > 0)
    expect_true(module_start > aliases_start)
    extract_js_strings(substr(entry, aliases_start, module_start - 1L))
  }), use.names = FALSE)
}

contract_modules <- function(contract_js) {
  entries <- extract_contract_entries(contract_js)
  lapply(entries, function(entry) {
    strings <- extract_js_strings(entry)
    geom <- strings[1]
    module_start <- regexpr("module:", entry, fixed = TRUE)[[1]]
    render_start <- regexpr("renderSelectors:", entry, fixed = TRUE)[[1]]
    expect_true(module_start > 0)
    expect_true(render_start > module_start)
    module <- extract_js_strings(substr(entry, module_start, render_start - 1L))[1]
    list(geom = geom, module = module)
  })
}

contract_render_selectors <- function(contract_js) {
  entries <- extract_contract_entries(contract_js)
  lapply(entries, function(entry) {
    strings <- extract_js_strings(entry)
    geom <- strings[1]
    render_start <- regexpr("renderSelectors:", entry, fixed = TRUE)[[1]]
    update_start <- regexpr("update:", entry, fixed = TRUE)[[1]]
    expect_true(render_start > 0)
    expect_true(update_start > render_start)
    selectors <- extract_js_strings(substr(entry, render_start, update_start - 1L))
    list(geom = geom, selectors = selectors)
  })
}

yaml_script_entries <- function(yaml) {
  lines <- trimws(strsplit(yaml, "\n", fixed = TRUE)[[1]])
  entries <- sub("^-\\s*", "", lines[grepl("^-\\s*.*\\.js$", lines)])
  entries[nzchar(entries)]
}

selector_class_tokens <- function(selector) {
  matches <- gregexpr("\\.[A-Za-z0-9_-]+", selector, perl = TRUE)[[1]]
  if (identical(matches, -1L)) {
    return(character())
  }
  tokens <- regmatches(selector, list(matches))[[1]]
  sub("^\\.", "", tokens)
}

selector_supported_by_module <- function(selector, module_js) {
  tokens <- selector_class_tokens(selector)
  if (!length(tokens)) {
    return(TRUE)
  }

  interval_tokens <- tokens[grepl("^geom-interval-", tokens)]
  if (length(interval_tokens) > 0) {
    tokens <- setdiff(tokens, interval_tokens)
    if (!grepl("geom-interval-", module_js, fixed = TRUE)) {
      return(FALSE)
    }
  }

  all(vapply(tokens, function(token) grepl(token, module_js, fixed = TRUE), logical(1)))
}

registered_aliases <- function() {
  geom_dir <- c(
    "inst/htmlwidgets/modules/geoms",
    file.path("..", "..", "inst", "htmlwidgets", "modules", "geoms"),
    system.file("htmlwidgets/modules/geoms", package = "gg2d3")
  )
  geom_dir <- geom_dir[nzchar(geom_dir) & dir.exists(geom_dir)][1]
  if (is.na(geom_dir)) {
    stop("Cannot find geom module directory", call. = FALSE)
  }

  files <- list.files(geom_dir, pattern = "\\.js$", full.names = TRUE)
  aliases <- unlist(lapply(files, function(file) {
    src <- paste(readLines(file, warn = FALSE), collapse = "\n")
    calls <- gregexpr("geomRegistry\\.register\\([^;]+\\);", src, perl = TRUE)[[1]]
    if (identical(calls, -1L)) {
      return(character())
    }
    extract_js_strings(paste(regmatches(src, list(calls))[[1]], collapse = "\n"))
  }), use.names = FALSE)
  sort(unique(aliases))
}

contract_update_selectors <- function(contract_js) {
  entries <- extract_contract_entries(contract_js)
  selectors <- unlist(lapply(entries, function(entry) {
    update_start <- regexpr("update:", entry, fixed = TRUE)[[1]]
    interactions_start <- regexpr("interactions:", entry, fixed = TRUE)[[1]]
    expect_true(update_start > 0)
    expect_true(interactions_start > update_start)
    update_block <- substr(entry, update_start, interactions_start - 1L)
    if (grepl("type: 'explicit-none'|type: \"explicit-none\"", update_block)) {
      return(character())
    }
    setdiff(extract_js_strings(update_block), c("selectors", "explicit-none"))
  }), use.names = FALSE)
  sort(unique(selectors))
}

contract_interaction_selectors <- function(contract_js, surface) {
  entries <- extract_contract_entries(contract_js)
  selectors <- unlist(lapply(entries, function(entry) {
    lines <- strsplit(entry, "\n", fixed = TRUE)[[1]]
    start <- grep(paste0("^        ", surface, ":"), lines)
    if (length(start) == 0L) {
      return(character())
    }
    starts <- grep("^        (events|brush|crosstalk):", lines)
    private_start <- grep("^      privateFields:", lines)
    end_candidates <- c(starts[starts > start[1]], private_start[private_start > start[1]])
    end <- if (length(end_candidates)) min(end_candidates) - 1L else length(lines)
    strings <- extract_js_strings(paste(lines[start[1]:end], collapse = "\n"))
    strings[grepl("^(\\.|[a-zA-Z]+[.#])", strings)]
  }), use.names = FALSE)
  sort(unique(selectors))
}

contract_update_exceptions <- function(contract_js) {
  entries <- extract_contract_entries(contract_js)
  lapply(entries, function(entry) {
    strings <- extract_js_strings(entry)
    geom <- strings[1]
    update_start <- regexpr("update:", entry, fixed = TRUE)[[1]]
    interactions_start <- regexpr("interactions:", entry, fixed = TRUE)[[1]]
    expect_true(update_start > 0)
    expect_true(interactions_start > update_start)
    update_block <- substr(entry, update_start, interactions_start - 1L)
    list(
      geom = geom,
      empty = grepl("selectors:\\s*\\[\\s*\\]", update_block),
      explicit_none = grepl("type:\\s*['\"]explicit-none['\"]", update_block),
      reason = grepl("reason:\\s*['\"][^'\"]+['\"]", update_block)
    )
  })
}

interaction_surface_block <- function(entry, surface) {
  lines <- strsplit(entry, "\n", fixed = TRUE)[[1]]
  start <- grep(paste0("^        ", surface, ":"), lines)
  if (length(start) == 0L) {
    return("")
  }
  starts <- grep("^        (events|brush|crosstalk):", lines)
  private_start <- grep("^      privateFields:", lines)
  end_candidates <- c(starts[starts > start[1]], private_start[private_start > start[1]])
  end <- if (length(end_candidates)) min(end_candidates) - 1L else length(lines)
  paste(lines[start[1]:end], collapse = "\n")
}

contract_interaction_exceptions <- function(contract_js) {
  entries <- extract_contract_entries(contract_js)
  unlist(lapply(entries, function(entry) {
    geom <- extract_js_strings(entry)[1]
    lapply(c("events", "brush", "crosstalk"), function(surface) {
      block <- interaction_surface_block(entry, surface)
      list(
        geom = geom,
        surface = surface,
        empty = grepl(":\\s*\\[\\s*\\]|selectors:\\s*\\[\\s*\\]", block),
        bare_empty = grepl(
          paste0("^\\s*", surface, ":\\s*\\[\\s*\\]"),
          block,
          perl = TRUE
        ),
        reason = grepl("reason:\\s*['\"][^'\"]+['\"]", block)
      )
    })
  }), recursive = FALSE)
}

contract_public_payloads <- function(contract_js) {
  entries <- extract_contract_entries(contract_js)
  lapply(entries, function(entry) {
    strings <- extract_js_strings(entry)
    geom <- strings[1]
    payload_match <- regexpr("publicPayload:\\s*(true|false)", entry, perl = TRUE)
    payload <- if (payload_match[[1]] > 0) {
      regmatches(entry, payload_match) == "publicPayload: true"
    } else {
      NA
    }
    list(geom = geom, publicPayload = payload)
  })
}

contract_private_fields <- function(contract_js) {
  entries <- extract_contract_entries(contract_js)
  sort(unique(unlist(lapply(entries, function(entry) {
    private_start <- regexpr("privateFields:", entry, fixed = TRUE)[[1]]
    payload_start <- regexpr("publicPayload:", entry, fixed = TRUE)[[1]]
    expect_true(private_start > 0)
    expect_true(payload_start > private_start)
    extract_js_strings(substr(entry, private_start, payload_start - 1L))
  }), use.names = FALSE)))
}

test_that("geom contract lists every registered renderer alias", {
  contract_js <- read_module("inst/htmlwidgets/modules/geom-contracts.js")

  expect_setequal(contract_aliases(contract_js), registered_aliases())
})

test_that("registered renderer aliases are covered by geom contract", {
  contract_js <- read_module("inst/htmlwidgets/modules/geom-contracts.js")
  expected_aliases <- c(
    "point", "line", "path", "polygon", "bar", "col", "rect", "tile",
    "text", "label", "area", "ribbon", "segment", "hline", "vline", "abline",
    "dotplot", "rug", "errorbar", "linerange", "pointrange", "boxplot",
    "violin", "density", "smooth", "sf", "sf_text", "sf_label"
  )

  aliases <- contract_aliases(contract_js)
  expect_true(all(expected_aliases %in% aliases))
  expect_true(all(registered_aliases() %in% aliases))
})

test_that("geom contract module paths and htmlwidgets load order are complete", {
  contract_js <- read_module("inst/htmlwidgets/modules/geom-contracts.js")
  yaml <- read_module("inst/htmlwidgets/gg2d3.yaml")
  modules <- contract_modules(contract_js)
  scripts <- yaml_script_entries(yaml)

  for (module in modules) {
    path <- file.path("inst/htmlwidgets/modules", module$module)
    expect_true(
      file.exists(path) || file.exists(file.path("..", "..", path)) ||
        nzchar(system.file(sub("^inst/", "", path), package = "gg2d3")),
      info = paste("Missing contract module:", module$geom, module$module)
    )
    expect_true(
      module$module %in% scripts,
      info = paste("Missing yaml script:", module$geom, module$module)
    )
  }

  ordered_scripts <- c(
    "geom-contracts.js", "public-data.js", "tooltip.js", "events.js",
    "brush.js", "crosstalk.js", "geom-registry.js"
  )
  for (later in ordered_scripts[-1]) {
    expect_true(
      match("geom-contracts.js", scripts) < match(later, scripts),
      info = paste("Load order drift:", "geom-contracts.js", "before", later)
    )
  }

  for (module in unique(vapply(modules, `[[`, character(1), "module"))) {
    expect_true(
      match("geom-registry.js", scripts) < match(module, scripts),
      info = paste("Load order drift:", "geom-registry.js", "before", module)
    )
  }
})

test_that("geom contract render selectors are produced by declared renderer modules", {
  contract_js <- read_module("inst/htmlwidgets/modules/geom-contracts.js")
  modules <- contract_modules(contract_js)
  selectors <- contract_render_selectors(contract_js)

  for (i in seq_along(modules)) {
    module_js <- read_module(file.path("inst/htmlwidgets/modules", modules[[i]]$module))
    for (selector in selectors[[i]]$selectors) {
      expect_true(
        selector_supported_by_module(selector, module_js),
        info = paste(
          "Missing renderer selector:",
          selectors[[i]]$geom,
          modules[[i]]$module,
          selector
        )
      )
    }
  }
})

test_that("geom contract update selectors match updateGeoms source", {
  contract_js <- read_module("inst/htmlwidgets/modules/geom-contracts.js")
  registry_js <- read_module("inst/htmlwidgets/modules/geom-registry.js")

  selectors <- contract_update_selectors(contract_js)
  expect_true(length(selectors) > 0)
  for (selector in selectors) {
    expect_true(
      grepl(selector, registry_js, fixed = TRUE),
      info = paste("Missing updateGeoms selector:", selector)
    )
  }
})

test_that("geom contract exposes private renderer fields", {
  contract_js <- read_module("inst/htmlwidgets/modules/geom-contracts.js")
  private_fields <- c(
    "_polygonPoints", "_sourceIndex", "_geom", "_centroid",
    "_sfFamily", "_sfAnchor", "_pointCoord", "_pointIndex"
  )

  for (field in private_fields) {
    expect_match(contract_js, field, fixed = TRUE)
  }
})

test_that("events and brush selector contracts cover interactive geoms", {
  contract_js <- read_module("inst/htmlwidgets/modules/geom-contracts.js")
  events_js <- read_module("inst/htmlwidgets/modules/events.js")
  brush_js <- read_module("inst/htmlwidgets/modules/brush.js")
  expected <- c(
    "circle.geom-point", "rect.geom-bar", "rect.geom-rect",
    "path.geom-line", "path.geom-polygon", "path.geom-area",
    "path.geom-density", "path.geom-smooth", "path.geom-ribbon",
    "path.geom-violin", ".geom-sf", "text.geom-text", "g.geom-label",
    "line.geom-segment", "rect.geom-boxplot-box",
    "circle.geom-boxplot-outlier", "circle.geom-dotplot",
    "line.geom-rug", "line.interval-line", "line.errorbar-cap-top",
    "line.errorbar-cap-bottom", "circle.pointrange-point"
  )

  expect_true(all(expected %in% contract_interaction_selectors(contract_js, "events")))
  expect_true(all(expected %in% contract_interaction_selectors(contract_js, "brush")))
  expect_match(events_js, "selectorsFor\\('events'\\)")
  expect_match(brush_js, "selectorsFor\\('brush'\\)")
})

test_that("brush hit testing supports anchored label groups", {
  contract_js <- read_module("inst/htmlwidgets/modules/geom-contracts.js")
  brush_js <- read_module("inst/htmlwidgets/modules/brush.js")

  expect_true("g.geom-label" %in% contract_interaction_selectors(contract_js, "brush"))
  expect_match(brush_js, "var anchoredCx = parseFloat\\(node\\.getAttribute\\('data-cx'\\)\\)")
  expect_match(brush_js, "var anchoredCy = parseFloat\\(node\\.getAttribute\\('data-cy'\\)\\)")
  expect_match(brush_js, "isPointInPixelRect\\(anchoredCx, anchoredCy, rect\\)")

  anchor_branch <- regexpr("anchoredCx", brush_js)
  tag_branch <- regexpr("tagName", brush_js)
  expect_true(anchor_branch[[1]] > 0)
  expect_true(tag_branch[[1]] > anchor_branch[[1]])
})

test_that("crosstalk selector contract preserves intentional differences", {
  contract_js <- read_module("inst/htmlwidgets/modules/geom-contracts.js")
  crosstalk_js <- read_module("inst/htmlwidgets/modules/crosstalk.js")
  expected <- c(
    "circle.geom-point", "rect.geom-bar", "rect.geom-rect",
    "path.geom-line", "path.geom-polygon", "path.geom-area",
    "path.geom-density", "path.geom-smooth", "path.geom-ribbon",
    "path.geom-violin", ".geom-sf", "text.geom-text", "g.geom-label",
    "line.geom-segment", "rect.geom-boxplot-box",
    "circle.geom-boxplot-outlier"
  )

  expect_true(all(expected %in% contract_interaction_selectors(contract_js, "crosstalk")))
  expect_match(crosstalk_js, "selectorsFor\\('crosstalk'\\)")
  expect_match(contract_js, "crosstalk.js does not currently bind dotplot marks", fixed = TRUE)
  expect_match(contract_js, "crosstalk.js does not currently bind rug marks", fixed = TRUE)
  expect_match(contract_js, "crosstalk.js does not currently bind interval component marks", fixed = TRUE)
})

test_that("geom contract exceptions are explicit and reason-bearing", {
  contract_js <- read_module("inst/htmlwidgets/modules/geom-contracts.js")

  for (exception in contract_update_exceptions(contract_js)) {
    if (exception$empty) {
      expect_true(
        exception$explicit_none,
        info = paste("Missing explicit update exception:", exception$geom)
      )
      expect_true(
        exception$reason,
        info = paste("Missing update exception reason:", exception$geom)
      )
    }
  }

  for (exception in contract_interaction_exceptions(contract_js)) {
    if (exception$empty) {
      expect_false(
        exception$bare_empty,
        info = paste("Bare empty interaction exception:", exception$geom, exception$surface)
      )
      expect_true(
        exception$reason,
        info = paste("Missing interaction exception reason:", exception$geom, exception$surface)
      )
    }
  }
})

test_that("public data sanitizer strips underscore-prefixed fields", {
  public_data_js <- read_module("inst/htmlwidgets/modules/public-data.js")
  yaml <- read_module("inst/htmlwidgets/gg2d3.yaml")

  expect_match(public_data_js, "window.gg2d3.publicData", fixed = TRUE)
  expect_match(public_data_js, "sanitizeDatum", fixed = TRUE)
  expect_match(public_data_js, "publicFieldNames", fixed = TRUE)
  expect_true(grepl("String\\(key\\)\\.startsWith\\('_'\\)|key\\.startsWith\\('_'\\)", public_data_js))
  expect_lt(
    regexpr("public-data\\.js", yaml)[[1]],
    regexpr("tooltip\\.js", yaml)[[1]]
  )
})

test_that("geom contract public payload expectations are sanitizer-covered", {
  contract_js <- read_module("inst/htmlwidgets/modules/geom-contracts.js")
  public_data_js <- read_module("inst/htmlwidgets/modules/public-data.js")
  payloads <- contract_public_payloads(contract_js)
  private_fields <- contract_private_fields(contract_js)

  for (payload in payloads) {
    expect_false(
      is.na(payload$publicPayload),
      info = paste("Missing publicPayload expectation:", payload$geom)
    )
  }

  for (field in private_fields) {
    expect_true(
      startsWith(field, "_"),
      info = paste("Private field is not underscore-prefixed:", field)
    )
  }

  expect_match(public_data_js, "sanitizeDatum", fixed = TRUE)
  expect_match(public_data_js, "String\\(key\\)\\.startsWith\\('_'\\)|key\\.startsWith\\('_'\\)")
})

test_that("tooltip events and brush delegate to public sanitizer", {
  events_js <- read_module("inst/htmlwidgets/modules/events.js")
  brush_js <- read_module("inst/htmlwidgets/modules/brush.js")
  tooltip_js <- read_module("inst/htmlwidgets/modules/tooltip.js")

  expect_match(events_js, "sanitizeEventDatum", fixed = TRUE)
  expect_match(brush_js, "sanitizeSelectedDatum", fixed = TRUE)
  expect_match(tooltip_js, "sanitizeTooltipDatum", fixed = TRUE)

  for (js in list(events_js, brush_js, tooltip_js)) {
    expect_match(js, "publicData.sanitizeDatum", fixed = TRUE)
  }
  expect_equal(audit_js_value(audit_js_context(c("public-data.js", "tooltip.js")),
    "window.gg2d3.tooltip.format({_geom:'private'}, {fields:'_geom'}, {})"), "")
})

test_that("polygon and sf private fields are contract-covered", {
  contract_js <- read_module("inst/htmlwidgets/modules/geom-contracts.js")
  test_sources <- paste(
    read_module("tests/testthat/test-polygon-interactivity.R"),
    read_module("tests/testthat/test-sf-interactivity.R"),
    read_module("tests/testthat/test-sf-annotations-interactivity.R"),
    sep = "\n"
  )
  private_fields <- c(
    "_polygonPoints", "_sourceIndex", "_geom", "_centroid",
    "_sfFamily", "_sfAnchor", "_pointCoord", "_pointIndex"
  )

  for (field in private_fields) {
    expect_match(contract_js, field, fixed = TRUE)
    expect_match(test_sources, field, fixed = TRUE)
  }
})
