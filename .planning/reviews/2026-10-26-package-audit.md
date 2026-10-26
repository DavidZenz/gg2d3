# gg2d3 package audit — 2026-10-26

The highest-value next work is correctness and release confidence: repair the update path, establish a consistent scale-space contract, escape tooltip data, and make facets and widget lifecycle behavior reliable. The existing renderer modules, shared geom contracts, compatibility helpers, and breadth of fixtures provide a useful foundation. Adding more geoms should follow these repairs.

This audit did not modify package implementation, documentation, or tests. Existing worktree and planning changes were left in place.

## Scope and verification

Inspected the R conversion pipeline and helpers, widget binding, scale factory, tooltip and interaction modules, representative geom renderers, package metadata, documentation, tests, and both GitHub Actions workflows. This is a targeted package-wide audit, not an exhaustive proof of every geom or spatial projection.

Local environment: R 4.6.1, ggplot2 4.0.3, testthat 3.3.2, sf 1.1.2, geojsonsf 2.0.5, chromote 0.5.1. R was available at `/opt/homebrew/Cellar/r/4.6.1_1/bin/Rscript` despite not being on PATH.

- Full test suite with `testthat::set_max_fails(Inf)` and a silent reporter: **2,412 passed expectations, 162 failed expectations, 14 test blocks with errors, 186 warnings, and 20 skipped test blocks**. Of 420 test blocks, 46 had a failure or error. These are local results, not a statement about current remote CI.
- Spatial failures are substantially contaminated by an environment problem: `s2.so` cannot load a required Abseil dynamic library. Direct `sf::st_is_valid()` on a valid square reproduces the loader error. gg2d3 then classifies that square as invalid. There is also an independent stale source-pattern assertion at `tests/testthat/test-sf-renderer.R:95`.
- Chromote could not launch Chrome in this environment. No fresh browser screenshot, DOM integration, or visual-parity pass is claimed.
- Executed R reproductions for valid log inputs, free categorical facets, guide merging, malformed direct IR, widget dimensions, and interaction payload placement.
- Executed JavaScript reproductions using Node, the actual vendored D3, and the actual scale/tooltip modules. Instrumented the widget's `draw()` entry to count calls while exercising its real update predicate; this verifies control flow, not browser rendering.
- Source build/install and `R CMD check --no-manual --no-vignettes --no-tests`: **0 errors, 2 warnings, 1 note**. The vignette warnings follow from deliberately omitting vignette building and do not establish a normal release-build failure. Examples, syntax, namespace loading, and documentation checks passed. Full tests were run separately as above.

## Prioritized findings

### 1. P1 — Updating data can leave the old plot visible

**Location:** `inst/htmlwidgets/gg2d3.js:774–791`.

The update predicate compares dimensions, coordinates, facets, scales, and guides, but excludes layers, panels, titles, axes, and theme. When that predicate matches, the branch only reapplies legend state. It neither rebinds new data nor updates marks or text.

**Reproduction:** Send two payloads with identical fixed scales, changing a point from x=1 to x=9 and the title from “Before” to “After.” The instrumented binding calls `draw()` only once; no data update function is called by the second branch.

**Improvement:** First restore correctness by redrawing whenever rendered content changes. Then introduce keyed joins with stable identities for incremental updates. Add an integration test that changes data, adds/removes rows, and changes titles while keeping scale limits fixed.

### 2. P1 — Tooltip data is inserted as executable HTML

**Location:** `inst/htmlwidgets/modules/tooltip.js:298–329`.

Default formatting interpolates field names and values into HTML and sends the result to `.html()`. Removing private data fields does not escape HTML.

**Reproduction:** Formatting `{label: '<img src=x onerror="example()">'}` returns an actual `<img>` tag with its event attribute intact. A data label containing markup can therefore reach the browser's HTML parser when hovered. The audit verified the HTML output; it did not execute the event handler in a browser.

**Improvement:** Render default field names and values using text nodes or escape them before HTML construction. If custom formatters intentionally return HTML, expose and document that as an explicit trusted formatter path. Cover both data values and field names with regression cases.

### 3. P1 — Nonlinear scales transform already-transformed data again

**Locations:** `R/ir_scale_helpers.R:164–185`; `inst/htmlwidgets/modules/scales.js:163–198,274–276`.

The IR retains ggplot2 built coordinates and ranges in transformed space, but D3 applies log/sqrt/symlog transforms again. Reverse scales also reverse a domain whose data was already negated by ggplot2.

**Reproduction with the actual D3 factory:** A transformed x=2 in domain [0.9,3.1] maps to 64.56 on a [0,100] range; linear placement in built space is 50. Sqrt gives 56.58 instead of 50 for x=2 in [1,3]. Reverse maps built values [-3,-2,-1] to [100,50,0] instead of [0,50,100].

**Improvement:** Specify which space each IR field occupies. For ggplot2 built coordinates, map transformed positions linearly to pixels and retain original/transform metadata for labels, tooltips, and inverse interactions. Alternatively, consistently invert all built values before using nonlinear D3 scales. Test actual positions and inverse brush/zoom values, not just transform names.

### 4. P1 — Valid positive log data can be rejected

**Location:** `R/ir_scale_helpers.R:10,179`.

The positivity check runs on the expanded, log-transformed range. Zero and negative logarithms are valid even though zero and negative original inputs are not.

**Reproduction:** Both positive input vectors `c(0.01,0.1,1)` and `c(1,10,100)` throw “Log scale on x-axis has non-positive domain.” Their built ranges are [-2.1,0.1] and [-0.1,2.1].

**Improvement:** Validate original input semantics or defer to ggplot2's existing handling. Do not require transformed coordinates to be positive. Include positive values below one and expansion across transformed zero in tests.

### 5. P1 — Free categorical facets can display the wrong categories

**Locations:** `R/as_d3_ir.R:29–55`; `R/ir_facet_helpers.R:10–18,80–91`; `inst/htmlwidgets/gg2d3.js:52–64`.

Discrete mapping uses the first x/y scale for every row. Panel domains also use those first scale objects, and the renderer only overrides continuous domains per panel.

**Reproduction:** Facet A contains apple/banana and facet B contains cherry/date with `scales="free_x"`. The IR stores apple/banana for both panels and rewrites B's rows to apple/banana.

**Improvement:** Resolve `SCALE_X` and `SCALE_Y` through each row's `PANEL` and facet layout. Carry panel-specific categorical domains through mark rendering and axes. Test facets with disjoint levels and different level counts.

### 6. P2 — Widget sizing gives IR defaults precedence over the container

**Locations:** `R/gg2d3.R:37,55`; `inst/htmlwidgets/gg2d3.js:235–236,839–843`.

`gg2d3(p,width=900,height=500)` produces widget dimensions 900×500 but IR dimensions 640×400. `draw()` prefers those IR dimensions even when htmlwidgets supplies a different size, including during resize.

**Improvement:** Define one sizing authority and use actual container dimensions during render and resize, with IR sizes as fallbacks. Verify an explicitly sized widget and a responsive container at two sizes.

### 7. P2 — Interactivity configuration and lifecycle are split across payload locations

**Locations:** `R/d3_tooltip.R`, `R/d3_zoom.R`, `R/d3_brush.R`, `R/d3_transitions.R`; `inst/htmlwidgets/gg2d3.js:246–247,825,846–866`; `inst/htmlwidgets/modules/zoom.js:157–159`.

R helpers store configuration at `widget$x$interactivity`, while update/resize and transition logic read `ir.interactivity`. Initial onRender hooks bridge some features, but resize deletes the SVG and reads the other configuration location. Brush and zoom are not reattached in the resize handler. `d3_transitions(duration=123)` also leaves that value outside the location read by zoom.

**Improvement:** Normalize configuration once in the widget binding and use a shared attach/update/cleanup path for initial render, data update, and resize. Ensure tooltip, hover, handlers, brush, zoom, Crosstalk bindings, and transition settings survive the lifecycle. Add integration tests for interaction after resizing and rerendering.

### 8. P2 — Spatial dependency failures are mislabeled as invalid user geometry

**Location:** `R/sf_utils.R:125–127`.

Every exception from `sf::st_is_valid()` becomes a FALSE validity vector. A loader/backend failure therefore rejects every geometry and emits a generic “unsupported, empty, invalid, or missing” warning.

**Reproduction:** The local missing Abseil dependency causes direct validity checks to fail. gg2d3 accepts zero rows from a valid square and records its skip reason as `invalid`.

**Improvement:** Preserve the underlying exception and report a spatial-backend failure distinctly. Keep individual invalid-geometry handling separate from inability to perform validation. Add a deterministic test that simulates a backend error. Repair/reinstall the local spatial stack separately before interpreting remaining spatial test failures; that system repair was outside this audit.

### 9. P2 — Guides merge by title even when they describe different variables

**Location:** `R/as_d3_ir.R:284–310`.

Matching titles trigger positional key merging without checking compatible key values or guide types.

**Reproduction:** Colour levels A/B/C and shape levels X/Y/Z with both legend titles set to “Group” become one legend labeled only A/B/C with the shape keys attached by row position. X/Y/Z labels disappear.

**Improvement:** Reuse ggplot2's trained guide identity where practical, or require compatible guide types and key values before merging. Join compatible keys by semantic identity rather than list position.

### 10. P2 — The documented raw tooltip formatter body fails

**Locations:** `R/d3_tooltip.R:36–38`; `inst/htmlwidgets/modules/tooltip.js:199–203,262–268`; `tests/testthat/test-interactivity.R:37–43`.

The R example and test use raw bodies referring to `field` and `value`. JavaScript compiles raw bodies with only a `d` parameter, so those examples throw a ReferenceError and fall back to default formatting. Full two-argument function expressions use a different working path.

**Improvement:** Choose and consistently implement the supported raw-body signature, or require explicit function expressions and update examples. Execute formatter callbacks in tests instead of checking only that the string was stored. Compile configured callbacks once rather than on every hover.

### 11. P2 — Direct IR input bypasses validation, and scale validation is shallow

**Locations:** `R/gg2d3.R:38–39`; `R/validate_ir.R:45–60`.

`gg2d3(list(scales=list(),layers=list()))` creates a widget despite missing x/y scale definitions. The direct-IR path does not call `validate_ir()`. The validator itself checks scale names but not a complete typed domain contract.

**Improvement:** Validate both public entry paths. Add an IR schema version, typed scale/domain checks, and clear compatibility errors for unsupported payloads. Keep intentionally empty layers distinct from malformed input.

## Test and release improvements

1. **Add a full package-check CI job.** Current workflows run website generation, website validation, and selected browser files; neither runs the complete test suite or `R CMD check`. Add a supported R/OS/ggplot2 matrix, with browser integration in a dedicated job.
2. **Prefer behavioral assertions for rendering.** A stale assertion at `test-sf-renderer.R:95` requires the literal source expression `layer.geom === "sf"`, although the implementation now calls `isSfLikeLayer()`. Many source-pattern tests can pass with broken behavior or fail after harmless refactoring. Keep wiring checks where useful, but verify payload-to-DOM behavior and actual mark positions.
3. **Replace the misleading performance/update checks.** `test-performance.R:3` measures only R IR conversion despite naming rendering, and applies an absolute one-second threshold. Its update test compares identical serialized IRs without invoking JavaScript. Separate reproducible conversion benchmarks from browser render/update benchmarks and actual correctness tests.
4. **Measure the facet cost.** `renderPanel()` clones and filters every layer's full data for each panel. Prepartition rows and spatial pairs by PANEL once per render to avoid repeating this work as panel counts grow. Profile before choosing further optimization.
5. **Make accessibility part of the widget API.** No keyboard/ARIA hooks were found in the shipped renderer modules. Add a meaningful SVG title/description, keyboard-operable legend actions, focus behavior, and a data-table alternative. Reduced-motion handling already provides a starting point, but must honor the normalized configuration.
6. **Tighten metadata and compatibility.** Current DESCRIPTION is still `0.0.0.9000` while documentation discusses v1.13. State an intentional version policy and tested ggplot2 range. Current local ggplot2 exports `calc_element`, so use its public namespace where supported. Keep remaining private API access in the compatibility module. `R CMD check` also identifies jsonlite as unused in runtime R code; move it to Suggests if it is only needed by tests/development.
7. **Refresh support documentation.** AGENTS.md's geom inventory and “no legends or facets” limitation are obsolete. README claims such as continuous/categorical “full parity” should be narrowed until the scale/facet issues above have behavioral coverage.

## Suggested delivery order

1. Escape default tooltip content and repair stale-data updates, with focused regression cases.
2. Fix scale-space semantics and log validation together; then close free categorical facet behavior.
3. Normalize interaction configuration, resizing, and lifecycle behavior; verify the documented formatter API.
4. Improve spatial error classification and establish a healthy spatial test environment; correct guide merging and direct-IR validation.
5. Add complete package CI, behavior-based browser tests, benchmarks, accessibility, and accurate release/support documentation.

Audit evidence was generated under `/tmp/gg2d3-audit-tests.json`, `/tmp/gg2d3-audit-test-results.rds`, `/tmp/gg2d3-audit-tests.log`, and `/tmp/gg2d3-audit-check/gg2d3.Rcheck/00check.log`. Temporary files may be removed by the operating system; the findings and verification summary above are retained in this report.
