# Testing gg2d3

Package tests protect observable contracts: R conversion and input validation,
deterministic JavaScript calculations, and eight opt-in browser scenarios.
Keep one primary owner for each behavior. Compare meaningful output with explicit
expected values or ggplot2 built data; do not match JavaScript implementation text.
Input tables cover distinct boundaries, not repeated defaults or upstream ggplot2
algorithms. Test helpers do not contain assertions about their own constants.

From the repository root:

```sh
Rscript -e 'devtools::test()'
NOT_CRAN=true GG2D3_BROWSER_VISUAL_SMOKE=true GG2D3_BROWSER_VISUAL_CI=true Rscript -e 'testthat::test_local(filter="browser")'
Rscript tools/spatial-preflight.R
```

Browser CI requires Chrome and healthy spatial dependencies. Local optional-tool
skips remain explicit. Browser artifacts are written under `test_output/`.

Generated-site validation, broad screenshot capture and manual sf fixture generation
are separate release checks. Build the site first, then run:

```sh
Rscript tools/validate-pkgdown-site.R --mode ci
NOT_CRAN=true GG2D3_BROWSER_VISUAL_SMOKE=true GG2D3_BROWSER_VISUAL_CI=true Rscript tools/test-release.R all
```

Use `site` or `visual` instead of `all` for a focused release check. The existing
pkgdown workflow runs these checks against the newly built site. Source-package
checks no longer depend on a generated website in the checkout.

The coverage disposition for the previous 436 cases is recorded in
`.planning/testing/test-reduction-coverage.csv`; completion evidence records named
cases, assertions, input-table rows, code size and timing separately. Moving a
check to the release suite is not counted as deleting coverage.
