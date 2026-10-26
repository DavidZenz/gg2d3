# Audit remediation closure — 2026-10-26

All 11 findings in `2026-10-26-package-audit.md` are fixed. Phases 60.1–60.6 are complete. Phase 61 retains its existing polygon scope and now depends on 60.6; Phase 62 remains the subsequent release handoff. No release, deployment, publication or merge was performed, and DESCRIPTION's package version is unchanged.

## Finding closure

| Audit finding | Implementation and regression evidence | Phase | Status |
|---|---|---|---|
| 1. Stale data updates | Full redraw of changed payloads; lifecycle/browser tests change rows, layers, titles, theme and guides. | 60.3 | Fixed |
| 2. Tooltip HTML injection | Escaped default field names, values and exception fallback; trusted custom HTML remains explicit. V8 and actual tooltip DOM regressions. | 60.2 | Fixed |
| 3. Double-transformed positions | IR v1 built-space linear positioning with shared inverse metadata. Actual D3 calculations and 12 browser transform/flip comparisons within one CSS pixel. | 60.4 | Fixed |
| 4. Rejected positive log inputs | Built log ranges may cross zero; below-one positive values and expanded ranges covered. | 60.4 | Fixed |
| 5. Wrong free-facet categories | Resolve each row through PANEL and layout scale IDs. Panel descriptors drive marks, labels, axes, grids, brush and synchronized zoom; wrap/grid browser regressions. | 60.5 | Fixed |
| 6. Ignored widget dimensions | Actual container sizes take precedence, with resize arguments and IR fallbacks. Explicit sizing and successive resize browser coverage. | 60.3 | Fixed |
| 7. Split interaction lifecycle | Outer configuration wins; one binding attachment path restores current marks and callbacks after redraw/resize. Preserve compatible legend filters and external Crosstalk state. | 60.3 | Fixed |
| 8. Backend failures called invalid geometry | Typed spatial error preserves parent cause; healthy geometry validation/serialization preflight and mocked backend regression. Polygon, point, line and annotation tests run with healthy backend. | 60.1 | Fixed |
| 9. Guides merged by title | Require matching mapped-variable identity, title and value/label keys; align keys by value. Incompatible discrete guides and colorbars stay separate. | 60.5 | Fixed |
| 10. Formatter signature mismatch | Complete per-field and whole-row functions supported; raw bodies retain legacy `d` semantics. Formatter compilation cached and exceptions tested. | 60.2 | Fixed |
| 11. Direct IR bypassed validation | Validate both entry paths. Strict version-1 structural/domain/panel/spatial checks, separate legacy normalization, future-version rejection and nonmutating validator regressions. | 60.4 | Fixed |

Focused tests are `tests/testthat/test-audit-{spatial,tooltip,lifecycle,scales,facets-guides,browser}.R` and `helper-audit-js.R`. Existing stale source-pattern guards now exercise behavior. The conversion fixture verifies 5,000 deterministic points without a misleading rendering speed threshold. Singleton JSON scale vectors, categorical rect bounds, annotation-only sf panels and ggplot2 3.5 label linewidth compatibility were also repaired when exposed by the full validation bundle.

## Final validation

| Gate | Result | Local evidence |
|---|---|---|
| Full suite, strict browser flags and healthy spatial backend | 3,649 passing expectations; 0 failures/errors; 37 classified warnings; 1 skipped manual fixture | `test_output/audit-remediation/tests-release.json` and `.rds` |
| ggplot2 3.5.0 compatibility suite | 2,770 passing expectations; 0 failures/errors; 25 classified warnings; 22 optional browser/manual skips | `test_output/audit-remediation/tests-ggplot2-3.5.0-full.json` and `.rds` |
| Built source package, vignettes and tests, R CMD check --no-manual | 0 errors, 0 warnings, 1 documented NOTE | `test_output/audit-remediation/package-check-verified.json`; `/tmp/gg2d3-remediation-verified-check/gg2d3.Rcheck/00check.log` |
| Generated help and README | Passed; source and generated files updated | `man/`, `README.md` |
| pkgdown build and validation | sf rendered; Crosstalk rendered; live v1 payload includes NAME Ashe / AREA 0.114 | `docs/`; `test_output/pkgdown-visual/` |
| Runtime freshness/syntax | All 32 nonvendored shipped JavaScript files pass syntax checks and generated article assets match source SHA256 | `inst/htmlwidgets/`; tracked `docs/articles/gg2d3_files/` |
| Real browser regressions | Current PNGs, DOM summaries and console logs produced | `test_output/browser-visual-smoke/audit-*`; `test_output/pkgdown-visual/` |
| Patch whitespace | git diff --check passed | Git working diff |

The test warnings have two distinct messages: upstream `st_point_on_surface` longitude/latitude caution, and the existing coordinate fixture's explicit panel-range fallback. The single full-suite skip is the old manual `visual test: date/time scales render correctly`; automated temporal/flip browser comparisons ran successfully. The package-check NOTE is the isolated compatibility use of `ggplot2:::plot_theme`; exported `calc_element()` is used where available. No unexplained package warnings remain.

## Environment and reproducibility

Local R is 4.6.1. Release testing uses ggplot2 4.0.3. The compatibility run uses ggplot2 3.5.0 on the same local R; it does not establish a local R 4.1 result. The new workflow configures release R on Linux/macOS/Windows and R 4.1 plus ggplot2 3.5.0 on Linux. Remote workflow runs were not dispatched in this task.

A missing system Abseil library prevented the installed s2 backend from loading. A temporary healthy s2 1.1.13 installation in `/tmp/gg2d3-audit-library` enabled real geometry validation, serialization and all spatial/browser fixtures. The system library was not modified. The current package was installed into that temporary library so pkgdown subprocesses used current code. ggplot2 3.5.0 is isolated in `/tmp/gg2d3-compat-library`.

For local reproduction, set `.libPaths(c("/tmp/gg2d3-audit-library", .libPaths()))`, export `R_LIBS_USER` to that directory for subprocesses, and use `NOT_CRAN=true`, `GG2D3_BROWSER_VISUAL_SMOKE=true`, `GG2D3_BROWSER_VISUAL_CI=true`. Run `Rscript tools/spatial-preflight.R`, `devtools::document()`, `devtools::test()`, a vignette-building source build and check, then pkgdown build/validation and browser capture. This machine's Rscript is `/opt/homebrew/Cellar/r/4.6.1_1/bin/Rscript`; it is not on the default PATH. Chrome requires a local debugging port accessible to Chromote. These temporary libraries/artifacts can be removed by the operating system; this committed ledger retains their results.

## Boundaries and handoff

Incremental animated updates, accessibility expansion, performance optimization, arbitrary custom inverse transforms, projection-aware sf zoom and new geom support remain deferred. The existing polygon-hole/topology plans are unchanged. Legacy unversioned IR retains its interpretation and warns once for transformed scales; new output uses version 1. CI browser tooling and spatial preflight are required; explicit optional local skips remain supported. jsonlite is a suggested development/test dependency. Public documentation now describes focused coverage and limitations instead of broad parity guarantees.
