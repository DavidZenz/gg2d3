# Phase 62 - Existing patterns

| Target | Reuse | Constraint |
|---|---|---|
| R/as_d3_ir.R:68-104 | R/sf_utils.R:309-399 | Keep producer calls, row metadata and returning payload$layer. Append an sfc as one batch; use character panel keys and sfc concatenation. |
| tests/testthat/test-sf-aggregation.R | tests/testthat/test-sf-ir.R:141-194 and test-sf-annotations-ir.R:82-175 | Establish the public fixture before implementing the helper. Assert concrete bbox, accepted rows, geometry order and unpopulated panel behavior. |
| tests/testthat/test-sf-browser.R | tests/testthat/helper-browser-contracts.R plus test-sf-annotations-browser.R | Use browser_contract, browser_exercise_mark, expect_public_browser_rows, finish_browser_contract and close the session even on failure. |
| Interaction coverage | inst/htmlwidgets/modules/geom-contracts.js:365-421 and tests/testthat/test-identity.R | Use .geom-sf and family selectors, source keys inside IR only. No added public payload metadata. |
| Compatibility inventory | R/ggplot2_compat.R and tests/testthat/test-ggplot2-compat.R | Preserve fallbacks. Differentiate a confirmed change from dependency risk. |
| tools/inspect-pkgdown-publication.R | tools/validate-pkgdown-site.R:27,41 and tools/release-tests/helper-pkgdown-site.R:444 | Both discovery and source must use the relocated helper. The resolver currently tries local docs even with an explicit root; prevent that fallback for supplied roots. Call the CLI against two distinct roots. |
| NEWS.md and release evidence | tools/release-tests/test-pkgdown-site.R, test-pkgdown-visual.R, tools/test-release.R | Keep historical NEWS phrases. Use generated docs; raw JSON, browser logs and screenshots stay in test_output/. |
| Candidate PR | .github/workflows/R-CMD-check.yaml, pkgdown.yaml, browser-visual-smoke.yaml | Require all four check jobs plus site and browser jobs; verify artifacts independently. No release or deploy event. |

## Baselines

Phase 61's recorded R path and Chromium flags are useful environment guidance, not fresh proof. Do not run its phase-specific final-bundle gate on new sources. Check project paths in the new candidate; prior phase observations and localhost caches are not current artifacts.
