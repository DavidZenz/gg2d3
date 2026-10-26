#!/usr/bin/env Rscript
# Run from the repository root after building docs/.
suite <- commandArgs(trailingOnly = TRUE)
suite <- if (length(suite)) match.arg(suite[[1]], c("all", "site", "visual")) else "all"
pkgload::load_all(quiet = TRUE)
env <- new.env(parent = globalenv())
testthat::source_test_helpers("tests/testthat", env = env)
filter <- switch(suite, site = "^pkgdown-site$", visual = "pkgdown-visual|browser-visual-smoke|sf-visual", all = NULL)
results <- testthat::test_dir("tools/release-tests", filter = filter, env = env,
                              reporter = "summary", stop_on_failure = FALSE)
df <- as.data.frame(results)
dir.create("test_output/test-reduction", recursive = TRUE, showWarnings = FALSE)
saveRDS(results, paste0("test_output/test-reduction/release-", suite, ".rds"))
summary <- list(cases = nrow(df), passed = sum(df$passed), failed = sum(df$failed),
                error = sum(df$error), skipped = sum(df$skipped), warning = sum(df$warning),
                seconds = sum(df$real))
jsonlite::write_json(summary, paste0("test_output/test-reduction/release-", suite, ".json"),
                     auto_unbox = TRUE, pretty = TRUE)
if (any(df$failed > 0 | df$error)) quit(status = 1)
