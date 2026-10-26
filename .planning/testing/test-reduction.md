# Compact test suite — completion evidence (2026-10-26)

The package now has **106 named cases**, down from 436. The website/release suite
has 16 cases outside ordinary package tests. Across both suites there are 122
cases: **314 fewer named cases (72%)**, accounting for relocation separately.
Production R/JavaScript, exported APIs, dependencies, package version and the
release-R/R-4.1 CI matrix were not changed.

## Measurements

| Measure | Before | Package now | Separate release checks |
|---|---:|---:|---:|
| Named cases | 436 | 106 (98 nonbrowser + 8 browser) | 16 |
| Passing assertions | 3,638 | 832 | 268 |
| R test/helper source lines | 12,513 | 3,082 | 2,342 |
| Recorded test execution seconds | 125.576 | 34.902 | 33.116 |

Package source is approximately 75% smaller. Including relocated release code,
R test/helper source fell to 5,424 lines, approximately 57% smaller.
Times describe these local executions, not a performance threshold or a promise
about CI elapsed time. The baseline combines the latest nonbrowser results before
this work with unchanged browser results from the previous complete run.

The explicit input matrices execute **96 rows across 13 tables**, recorded in
`test-reduction-inputs.csv`; fixed fixtures and per-mark data rows are not folded
into that figure. Examples include 22 R geom/stat variants, 22 live Cartesian geom
variants, 12 malformed-IR mutations and 12 transform/flip browser combinations.
These are distinct inputs inside named cases, not additional named tests.

## Coverage accounting

`test-reduction-coverage.csv` records the disposition of every original case:
90 retained as primary cases, 329 replaced/consolidated,
1 redundant conversion-volume case removed, and 16
relocated release cases. New behavioral cases replace the accumulated
setup, source-pattern and metadata-only checks. Relocation is not counted as deletion.

Primary contract owners:

| Contract | Owner |
|---|---|
| Public widget API, argument boundaries, composition, SharedData and suppressed sf zoom | test-api + test-audit-lifecycle |
| Required geom/stat fields and built values | test-geoms; polygon, rect/tile and label IR cases |
| Versioning, legacy bridge, malformed structures and optional diagnostics | test-audit-scales + test-validate-ir + sf IR |
| Scales, temporal units, factor order/NA/drop and coordinates | audit scales, date, IR and coord cases |
| Layout, secondary axes, theme, facets and guide identity | layout/theme/facet/legend cases + audit facets-guides |
| Spatial families, CRS, invalid/empty/missing rows, parallel arrays, attributes, annotations and bboxes | sf-utils, sf-ir, sf-annotations-ir + audit-spatial |
| Runtime module/alias wiring, sanitizer, formatter and inverse calculations | renderer-wiring-contracts + audit tooltip/scales + V8 layout regression |
| Real rendering, redraw, resizing, callbacks, zoom paths, legends and linked selection | eight browser scenarios |
| Generated-site contents, live payloads, broad captures and manual fixture output | tools/release-tests through tools/test-release.R |

All 11 audit regressions remain covered: changed payloads, escaped tooltip content,
built-space positioning, valid log inputs, free categorical panels, dimensions,
interaction lifecycle, typed backend failures, semantic guide merging, formatter
signatures/caching, and validation of both public IR paths. Path zoom assertions
execute the actual density outline and smooth ribbon updates, replacing the old
source-proximity checks. Polygon holes remain a separate Phase 61 task.

## Validation

- Final nonbrowser run: 98 cases, 689 passing assertions, zero failures/errors/skips.
- Strict Chrome/spatial run: eight cases, 143 passing assertions, zero failures/errors/skips.
- ggplot2 3.5.0 compatibility run: 98 cases, 689 passing assertions, zero failures/errors/skips on local R 4.6.1.
- Website/release run: 16 cases, 268 passing assertions, zero failures/errors/skips.
- Generated-site validator: sf rendered, Crosstalk rendered.
- git diff --check passes. No runtime source changed.

Package test warnings are existing longitude/latitude `st_point_on_surface` cautions
and the coordinate fixture's documented range fallback; release warnings are the
same spatial caution. The final browser evidence combines seven unchanged passing
cases with the final Cartesian rerun after correcting a testthat assertion argument.
Artifacts are under `test_output/test-reduction/`, `test_output/test-reduction-compat/`
and the existing browser artifact directories.

The local spatial stack uses the previously prepared temporary healthy library;
the system installation remains untouched. The multi-OS/R-4.1 GitHub Actions matrix
is preserved but was not dispatched: these commits are local. Local compatibility
results do not establish an R 4.1 or Windows/macOS CI result.

## Handoff

`tests/README.md` documents package, browser and release commands. The pkgdown job
runs the release entrypoint after building and validating its site; the dedicated
browser job runs only the focused browser cases. Active Phase 61 commands use
current paths, load helpers through test_local, and require browser execution
without skips. Its classification/review gates and polygon scope are preserved.
Historical evidence, production files, and unrelated worktree/cache changes are untouched.
