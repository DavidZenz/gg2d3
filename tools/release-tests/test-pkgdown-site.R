test_that("source pkgdown article exposes the sf support and skip contract", {
  pkgdown_site_skip_if_source_docs_unavailable()
  pkgdown_site_validate_source_contract()
})

test_that("generated pkgdown marker contract names article and widget evidence", {
  pkgdown_site_validate_marker_contract()
})

test_that("generated pkgdown article contains current sf support text", {
  pkgdown_site_skip_if_generated_docs_unavailable()
  pkgdown_site_validate_generated_article_text()
})

test_that("maintainer diagnostics are not published as a pkgdown article", {
  pkgdown_site_skip_if_generated_docs_unavailable()
  testthat::expect_false(
    pkgdown_site_has_path("docs/articles/d3-drawing-diagnostics.html"),
    info = "Maintainer diagnostics should remain outside the public pkgdown articles"
  )
  pkgdown_site_expect_text_contains(
    "docs/index.html",
    'href="https://github.com/DavidZenz/gg2d3/blob/master/vignettes/d3-drawing-diagnostics.md"'
  )
})

test_that("generated pkgdown article embeds gg2d3 widget dependencies", {
  pkgdown_site_skip_if_generated_docs_unavailable()
  pkgdown_site_validate_widget_dependencies()
})

test_that("generated pkgdown article records an sf render or skip outcome", {
  pkgdown_site_skip_if_generated_docs_unavailable()
  pkgdown_site_expect_sf_outcome(require_rendered_sf = FALSE)
})

test_that("generated sf widget preserves source fields for tooltip values", {
  pkgdown_site_skip_if_generated_docs_unavailable()
  testthat::skip_if(
    !identical(pkgdown_site_sf_outcome(), "rendered"),
    "generated sf article is optional and was classified as skipped"
  )

  html <- pkgdown_site_read_text("docs/articles/gg2d3.html")
  testthat::expect_true(
    grepl('"NAME":"Ashe"', html, fixed = TRUE),
    info = "sf payload should preserve the source NAME field"
  )
  testthat::expect_true(
    grepl('"AREA":0.114', html, fixed = TRUE),
    info = "sf payload should preserve numeric AREA rather than the fill colour"
  )
  testthat::expect_true(
    grepl('"aes_by_var":{"AREA":"fill"}', html, fixed = TRUE),
    info = "sf payload should retain the AREA-to-fill mapping separately"
  )
})

test_that("generated pkgdown NEWS and reference pages reflect current support", {
  pkgdown_site_skip_if_generated_docs_unavailable()
  pkgdown_site_validate_news_and_reference()
})

test_that("generated pkgdown quick gate validates current site evidence", {
  pkgdown_site_skip_if_generated_docs_unavailable()
  pkgdown_site_validate_quick(require_rendered_sf = FALSE)
})

test_that("publication site-root validator accepts generated docs as a site root", {
  pkgdown_site_skip_if_generated_docs_unavailable()
  site_root <- if (dir.exists("docs")) {
    "docs"
  } else if (dir.exists(file.path("..", "..", "docs"))) {
    file.path("..", "..", "docs")
  } else {
    testthat::skip("generated docs site is not available")
  }
  pkgdown_site_validate_publication(site_root = site_root, require_rendered_sf = FALSE)
})

test_that("publication site-root paths take precedence over local docs", {
  root <- tempfile("pkgdown-local-")
  site_root <- tempfile("pkgdown-artifact-")
  dir.create(file.path(root, "docs", "articles"), recursive = TRUE)
  dir.create(file.path(site_root, "articles"), recursive = TRUE)

  writeLines(
    c("sf family maps with", "PKGDOWN_SF_OPTIONAL_SKIP"),
    file.path(root, "docs", "articles", "gg2d3.html")
  )
  writeLines(
    "PKGDOWN_SF_OPTIONAL_SKIP",
    file.path(root, "docs", "articles", "gg2d3.md")
  )
  writeLines(
    c(
      "sf family maps with",
      paste0(
        '<script>{"layers":[{"geom":"sf","sf_family":"polygon",',
        '"sf_diagnostics":{}}]}</script>'
      )
    ),
    file.path(site_root, "articles", "gg2d3.html")
  )
  writeLines(
    "sf family maps with",
    file.path(site_root, "articles", "gg2d3.md")
  )

  testthat::expect_identical(
    pkgdown_site_sf_outcome(root = root, site_root = site_root),
    "rendered"
  )
})

test_that("publication CLI checks only the requested site, even beside complete docs", {
  pkgdown_site_skip_if_generated_docs_unavailable()
  script <- normalizePath(pkgdown_site_resolve_path("tools/inspect-pkgdown-publication.R"))
  article <- normalizePath(pkgdown_site_resolve_path("docs/articles/gg2d3.html"))
  inspect <- function(site_root) {
    log <- tempfile("pkgdown-inspection-")
    status <- system2(
      file.path(R.home("bin"), "Rscript"),
      c(
        "--vanilla", shQuote(script), "--site-root", shQuote(site_root),
        "--require-rendered-sf", if (pkgdown_site_spatial_loadable()) "true" else "false",
        "--require-rendered-crosstalk", if (pkgdown_site_crosstalk_loadable()) "true" else "false"
      ),
      stdout = log, stderr = log
    )
    list(status = status, output = paste(readLines(log, warn = FALSE), collapse = "\n"))
  }

  complete <- inspect(dirname(dirname(article)))
  expect_equal(complete$status, 0L, info = complete$output)
  expect_match(complete$output, "Pkgdown publication inspection passed", fixed = TRUE)

  partial <- tempfile("partial site ")
  dir.create(file.path(partial, "articles"), recursive = TRUE)
  expect_true(file.copy(article, file.path(partial, "articles")))
  incomplete <- inspect(partial)
  expect_false(incomplete$status == 0L)
  expect_match(incomplete$output, "Cannot find generated pkgdown path: docs/articles/gg2d3.md",
               fixed = TRUE)
})
