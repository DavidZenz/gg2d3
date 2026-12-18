# Phase 61: Bounded Geometry Polish Tranche - Research

**Researched:** 2026-10-01
**Domain:** R/ggplot2 built-data to IR conversion, D3/SVG compound polygon paths, and renderer interaction contracts
**Confidence:** MEDIUM

<user_constraints>
## User Constraints (from CONTEXT.md)

### Phase Boundary
Select and close one evidence-backed, bounded geometry candidate without broadening gg2d3's public support contract. Start with a single interior-hole `geom_polygon()` case. Compare gg2d3 behavior with ggplot2 and existing tests before implementation. If a mismatch is reproduced, implement only when the change remains within the existing polygon IR/renderer boundary and preserves tooltip, hover, brush, Crosstalk, facet, and update-path contracts. A verified non-issue or explicit non-goal is also a valid closure; broad GIS topology repair, scale-factory refactors, and new interaction semantics remain out of scope.

### Locked Decisions
- **D-01:** Audit a polygon with one interior hole first. Do not expand this candidate into a general polygon topology audit.
- **D-02:** If the single-hole case matches ggplot2, record it as a verified non-issue and close the candidate. If it differs, consider a fix only when it stays within the existing polygon IR/renderer and preserves the existing interaction contract.
- **D-03:** A shared scale or interaction change is eligible only when the behavior is isolated, has focused regression coverage, and does not alter shared contracts.
- **D-04:** Keep Phase 51's transformed rect/tile issue at the shared scale-factory boundary deferred unless new evidence proves a smaller isolated fix. If a candidate requires a broader shared-scale or interaction refactor, record the evidence and defer it.
- **D-05:** Add no new interaction semantics. Preserve tooltip, hover, brush, Crosstalk, facet, and update-path behavior for affected geoms.
- **D-06:** Classify candidates with a reproducible ggplot2 comparison and focused IR/renderer tests. For visually material changes, inspect the live SVG in a browser and smoke-test affected interactions; pixel-diff evidence is not required.
- **D-07:** Verify the interaction paths a geometry change can affect and rely on existing focused coverage for unrelated paths.
- **D-08:** If focused checks do not reproduce a mismatch, record a verified non-issue. Do not publish a limitation based on uncertainty alone; keep unresolved evidence gaps internal.
- **D-09:** Keep one primary geometry candidate with its regression and documentation follow-ups. Prefer a bounded code fix when evidence justifies one, but do not force a patch; a verified non-issue or explicit non-goal can close the candidate under GEOM-01.
- **D-10:** Add a secondary item only when it is a directly related follow-up on the same geometry path; defer independent gaps.
- **D-11:** Make targeted updates to relevant public documentation and internal diagnostics, accurately naming confirmed behavior and adjacent non-goals. Do not perform a broad documentation refresh unless evidence identifies stale wording in those surfaces.

### Claude's Discretion
- Choose the smallest useful ggplot2 fixture and focused test locations, following existing built-data-versus-IR and renderer test patterns.
- Select which relevant public documentation surfaces require edits based on the eventual evidence, while satisfying GEOM-03.

### Deferred Ideas (OUT OF SCOPE)
None — discussion stayed within Phase 61's scope. Broader GIS topology repair, independent geometry candidates, and broad scale/interaction refactors remain excluded.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| GEOM-01 | At least one deferred geometry gap is selected through source-backed classification and closed with implementation, explicit non-goal documentation, or a verified non-issue outcome. | The focused `subgroup`/`rule` gap is present in current IR and renderer boundaries; existing IR fixtures do not prove browser parity. Plan a staged ggplot2-built-data, IR, renderer, and live-browser comparison before choosing the closure outcome. [VERIFIED: `R/ir_layer_helpers.R`, polygon tests; CITED: ggplot2 polygon reference] |
| GEOM-02 | Geometry polish changes preserve existing tooltip, hover, brush, Crosstalk, facet, and update-path contracts for affected geoms. | Preserve one SVG path and representative datum per polygon `group`; test private ring metadata, existing selectors/payload sanitizers, facet counts, Crosstalk keys, brush behavior, and the separately implemented zoom/update path. [VERIFIED: polygon renderer, `geom-registry.js`, polygon interaction/browser tests] |
| GEOM-03 | Public documentation names the shipped geometry polish and adjacent non-goals without implying broad GIS topology repair, ggrepel, rich text, or basemap support. | Target the ordinary polygon support text in `README.Rmd`, `vignettes/gg2d3.Rmd`, `R/gg2d3.R` help source, and `vignettes/d3-drawing-diagnostics.md`; regenerate README/help from their sources. [VERIFIED: documentation source files and project instructions] |
</phase_requirements>

## Summary

The bounded candidate is ordinary `geom_polygon()` with one interior ring. ggplot2's reference defines `group` as the polygon identity, `subgroup` as the outer/hole ring distinction, and `rule` as the hole fill interpretation. Current gg2d3 IR row filtering omits `subgroup`, its layer parameter helper does not pass the polygon `rule`, and the current renderer closes all valid rows in one `group` as one line. This is strong source evidence of a representational gap, but it is not browser-rendered parity evidence. [CITED: ggplot2.tidyverse.org/reference/geom_polygon.html] [VERIFIED: `R/ir_layer_helpers.R`, `inst/htmlwidgets/modules/geoms/polygon.js`, `tests/testthat/test-polygon-ir.R`]

The smallest implementation boundary, if the exact donut comparison confirms a visible mismatch, is the existing polygon IR plus the polygon renderer and its separate zoom/update path. Keep one SVG `path.geom-polygon` per polygon `group`, serialize each ring as an independent closed subpath, and apply the `rule` via SVG `fill-rule`; keep ring metadata private so public tooltip/handler/brush/Crosstalk payloads remain representative source rows. If browser comparison does not reproduce a mismatch, close this candidate as a verified non-issue without adding a speculative limitation. [CITED: developer.mozilla.org/en-US/docs/Web/SVG/Reference/Attribute/fill-rule, d3js.org/d3-shape/curve, d3js.org/d3-path] [VERIFIED: polygon renderer, `geom-registry.js`, polygon interaction tests]

**Primary recommendation:** Plan classification first with a minimal one-hole fixture; only then choose a code fix or verified non-issue. If fixing, update both initial rendering and zoom/update path generation, preserve one path/datum per group, and limit support claims to the proven case. [VERIFIED: CONTEXT.md, polygon source/tests]

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Preserve ggplot2 ring metadata and `rule` in the IR | API / Backend (R package conversion) | Browser / Client | `as_d3_ir()` builds the serializable layer payload; renderer needs ring membership and rule metadata to form the SVG shape. [VERIFIED: `R/as_d3_ir.R`, `R/ir_layer_helpers.R`] |
| Build and fill compound SVG polygon paths | Browser / Client | API / Backend | D3 maps each ring to SVG coordinates and emits the path; the R layer supplies the ggplot2-built rows and geom parameter. [VERIFIED: `inst/htmlwidgets/modules/geoms/polygon.js`] [CITED: d3js.org/d3-shape/curve, developer.mozilla.org/en-US/docs/Web/SVG/Reference/Attribute/fill-rule] |
| Keep polygon geometry correct after zoom/update | Browser / Client | — | `geom-registry.js` recomputes polygon `d` independently from initial rendering, so both paths must share the compound-ring representation. [VERIFIED: `inst/htmlwidgets/modules/geom-registry.js`] |
| Preserve polygon interaction semantics | Browser / Client | API / Backend | Existing DOM selectors and callback sanitizers consume one path mark and its representative source-row datum. [VERIFIED: `geom-contracts.js`, events/brush/Crosstalk modules, polygon interaction/browser tests] |

## Project Constraints (from AGENTS.md)

- Keep the established three-layer flow: R/ggplot2 extraction in `R/as_d3_ir.R`, JSON-serializable IR, and D3 rendering in `inst/htmlwidgets/`; do not turn this candidate into a broader architecture or scale refactor. [VERIFIED: `AGENTS.md`, `CLAUDE.md`, CONTEXT.md]
- Keep D3 v7 vendored under `inst/htmlwidgets/lib/d3/`; do not introduce a remote runtime dependency. If the bundle is missing, the project instructions document downloading `https://d3js.org/d3.v7.min.js` to that path. [VERIFIED: `AGENTS.md`, local D3 bundle]
- Use the package workflow: `devtools::load_all()`, `devtools::document()`, `devtools::test()`, focused `testthat::test_file(...)`, and `devtools::build_readme()` as appropriate. [VERIFIED: `AGENTS.md`, `CLAUDE.md`]
- Treat `README.Rmd` as the README source and roxygen comments as generated package-help source; regenerate rather than hand-edit their outputs. [VERIFIED: project instructions and source/output file layout]
- The root instructions also say `geom_path()` sorts by x, but that statement is stale: the current line renderer preserves `geom_path()` order and only sorts `geom_line()` for numeric x. Do not use the stale note as Phase 61 evidence or expand scope to path ordering. [VERIFIED: `inst/htmlwidgets/modules/geoms/line.js`]
- No `.claude/skills/` or `.agents/skills/` directory or configured `gsd-researcher` skill was found. [VERIFIED: project skill discovery and `agent-skills` query]

## Standard Stack

### Core

| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| R | 4.6.1 installed; package declares `R (>= 4.1.0)` | ggplot2 build-data extraction and test execution | Existing package runtime and project workflow. [VERIFIED: local R probe, `DESCRIPTION`] |
| ggplot2 | 4.0.3 installed | Reference behavior and built layer rows | Existing `Imports` dependency and authoritative `geom_polygon()` semantics. [VERIFIED: local R probe, `DESCRIPTION`] [CITED: ggplot2.tidyverse.org/reference/geom_polygon.html] |
| D3.js | 7.9.0 vendored | SVG path generation and coordinate mapping | Existing local runtime bundle; `curveLinearClosed` and `d3.path()` already belong to this D3 boundary. [VERIFIED: local bundle header] [CITED: d3js.org/d3-shape/curve, d3js.org/d3-path] |

### Supporting

| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| testthat | 3.3.2 installed; `Suggests: testthat (>= 3.0.0)` | IR, renderer-source, and interaction regressions | Use existing polygon-focused test files; do not add a test framework. [VERIFIED: local R probe, `DESCRIPTION`] |
| chromote | 0.5.1 installed; `Suggests: chromote (>= 0.5.1)` | Live SVG/browser smoke tests | Use for the exact donut comparison and affected interaction checks when Chrome can launch. The current sandbox cannot launch a session. [VERIFIED: local R probe, `DESCRIPTION`, browser test run] |
| crosstalk | 1.2.2 installed; optional `Suggests` dependency | Linked-selection regression | Use the existing polygon Crosstalk fixture/path when checking representative keys. [VERIFIED: local R probe, `DESCRIPTION`, `test-polygon-browser.R`] |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Existing ggplot2 built rows plus one SVG compound path per group | Add a GIS/topology package or infer ring containment/winding | A new package or topology engine exceeds the locked one-hole boundary; use supplied `subgroup` and `rule` rather than infer topology. [VERIFIED: CONTEXT.md, REQUIREMENTS.md] |
| Existing D3 path APIs | Hand-build a general SVG path parser/serializer | D3 already provides closed-line generation and a path serializer; a custom general path layer adds no value for this bounded case. [CITED: d3js.org/d3-shape/curve, d3js.org/d3-path] |

**Installation:** No new package installation is expected. The phase uses existing declared dependencies and the vendored D3 bundle. [VERIFIED: CONTEXT.md, `DESCRIPTION`, `AGENTS.md`]

## Package Legitimacy Audit

Not applicable: no external package is proposed for installation in this phase. Existing package dependencies are already declared in `DESCRIPTION`. [VERIFIED: phase scope, `DESCRIPTION`]

## Architecture Patterns

### System Architecture Diagram

```text
ggplot2 plot --------------------------------------------------+
   |                                                           |
   v                                                           v
ggplot_build() layer rows + geom_params.rule            ggplot2 reference render
   |                                                           |
   v                                                           |
R IR whitelist/serializer (currently drops subgroup/rule)       |
   |                                                           |
   v                                                           |
htmlwidgets JSON -> panel scales -> polygon renderer <----------+
                         |           group -> ring subpaths -> one path/group
                         |                     |
                         |                     +-> initial SVG `d` + fill-rule
                         |                     +-> geom-registry zoom/update `d`
                         |                     +-> events/tooltip/brush/Crosstalk
                         v
             live-browser comparison and interaction smoke
                         |
               mismatch? -- yes --> bounded IR/renderer fix + regressions
                    |      no --> verified non-issue classification
                    +---------------------------> targeted docs/diagnostics
```

The diagram follows the existing R → IR → browser flow; the separate reference render and classification branch are required by Phase 61 decisions. [VERIFIED: `AGENTS.md`, CONTEXT.md, `R/as_d3_ir.R`, polygon modules/tests]

### Recommended Project Structure

```text
R/
  as_d3_ir.R                 # ggplot2 build and layer conversion
  ir_layer_helpers.R         # retained row fields and geom params
inst/htmlwidgets/modules/
  geoms/polygon.js           # initial polygon SVG path
  geom-registry.js           # zoom/update path recomputation
tests/testthat/
  test-polygon-ir.R
  test-polygon-renderer.R
  test-polygon-interactivity.R
  test-polygon-browser.R
```

These are the existing code and regression-test extension points; no new subsystem is indicated. [VERIFIED: repository files]

### Pattern 1: Classify Built Data Before Renderer Behavior

**What:** Use one fixture to compare the ggplot2 reference, `ggplot_build()` rows/geom parameters, gg2d3 IR, and the live SVG. The existing IR fixture already checks built `subgroup` and `rule` but explicitly expects the IR to omit them; it does not establish browser rendering parity. [VERIFIED: `tests/testthat/test-polygon-ir.R`, CONTEXT.md]

**When to use:** Before implementing any hole behavior; if the browser comparison shows no material mismatch, record the candidate as a verified non-issue and stop. [VERIFIED: CONTEXT.md D-02, D-06, D-08]

### Pattern 2: One Path per Polygon Group, Closed Subpath per Ring

**What:** Keep the existing mark identity at `group` level. If the browser comparison confirms a mismatch, split rows by private ring metadata within each `group`, call the existing closed-line generator for each ring, and combine the resulting SVG subpaths into a single `<path>` with the translated fill rule. Preserve row order within each ring. D3 documents `curveLinearClosed` as closing one generated polyline; SVG `fill-rule` applies to path subpaths. [CITED: d3js.org/d3-shape/curve, developer.mozilla.org/en-US/docs/Web/SVG/Reference/Attribute/fill-rule] [VERIFIED: current `polygon.js`, renderer tests]

**When to use:** Only for the confirmed one-interior-hole candidate; do not add containment inference, winding repair, self-intersection repair, or general GIS topology behavior. [VERIFIED: CONTEXT.md, `REQUIREMENTS.md`]

### Pattern 3: Keep Initial and Updated Geometry in Lockstep

**What:** Use the same ring structure/path generation for initial `polygon.js` output and `geom-registry.js` zoom/update recomputation. The current update hook consumes flat `_polygonPoints` and calls its own `curveLinearClosed` generator, so changing only initial rendering will regress after update. [VERIFIED: `inst/htmlwidgets/modules/geom-registry.js`, `test-polygon-renderer.R`]

**When to use:** Any polygon renderer change that alters geometry representation. Add focused coverage for both generated paths, while reusing existing update selector and contract tests. [VERIFIED: `geom-contracts.js`, `test-polygon-renderer.R`, CONTEXT.md D-05/D-07]

### Anti-Patterns to Avoid

- Do not treat `subgroup` rows as separate SVG marks: current event, brush, and Crosstalk selectors target one path per polygon group and use a representative row. [VERIFIED: polygon renderer, interaction/browser tests]
- Do not expose internal ring arrays as public callback fields; interaction modules strip underscore-prefixed fields, and the polygon contract lists `_polygonPoints` and `_sourceIndex` as private. [VERIFIED: `geom-contracts.js`, `events.js`, `brush.js`, `tooltip.js`]
- Do not fix the hole by changing shared scale factories or adding shape-aware brush semantics; neither is needed to encode multiple SVG subpaths and both exceed the locked boundary. [VERIFIED: CONTEXT.md D-03–D-05]

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Ring membership | Coordinate containment, orientation inference, or topology repair | ggplot2-built `group`/`subgroup` and geom `rule` | ggplot2 exposes the relevant group/ring semantics; general topology repair is explicitly out of scope. [CITED: ggplot2.tidyverse.org/reference/geom_polygon.html] [VERIFIED: CONTEXT.md, `REQUIREMENTS.md`] |
| Filled-hole semantics | A custom fill algorithm | SVG compound subpaths with `fill-rule` | SVG defines `evenodd` and `nonzero`; ggplot2 exposes `evenodd` and `winding`, so map values deliberately rather than implementing a raster/fill engine. [CITED: developer.mozilla.org/en-US/docs/Web/SVG/Reference/Attribute/fill-rule, stat.ethz.ch/R-manual/R-devel/library/grid/html/grid.path.html] |
| SVG path serialization | General path-string parsing or custom topology logic | Existing D3 `curveLinearClosed` per ring or bundled `d3.path()` | D3 already provides closed-line generation and serialized `moveTo`/`lineTo`/`closePath` commands. [CITED: d3js.org/d3-shape/curve, d3js.org/d3-path] |
| User interaction for holes | New ring-level callback, brush, or Crosstalk identity | One existing polygon path/datum per `group` | Existing tests define path-level selectors and representative source-row keys; new ring marks would alter those contracts. [VERIFIED: polygon interaction/browser tests, `geom-contracts.js`]

**Key insight:** A compound SVG path can represent separate closed rings without creating extra selectable marks; ring geometry and the user-facing polygon datum should remain separate concerns. [CITED: MDN SVG fill-rule, D3 path docs] [VERIFIED: polygon renderer interaction contract]

## Common Pitfalls

### Pitfall 1: Treating IR Equality as Rendered Parity

**What goes wrong:** A built-data-versus-IR fixture can confirm metadata loss but cannot by itself prove the browser displays a filled hole incorrectly. [VERIFIED: CONTEXT.md evidence caution, `test-polygon-ir.R`]

**How to avoid:** Compare one ggplot2 reference and gg2d3 live SVG using the same minimal fixture; inspect ring fill in the browser before choosing implementation, non-issue, or non-goal. [VERIFIED: CONTEXT.md D-06/D-08]

### Pitfall 2: Fixing Only Initial Render

**What goes wrong:** Zoom/update rebuilds polygon `d` through a separate flat `_polygonPoints` path and can discard compound rings. [VERIFIED: `inst/htmlwidgets/modules/geom-registry.js`]

**How to avoid:** Update both initial and update path generation and assert they preserve the same number of closed subpaths. [VERIFIED: renderer source and contract tests]

### Pitfall 3: Breaking Existing Mark Identity

**What goes wrong:** One SVG path per ring would duplicate representative datums/Crosstalk keys and change brush/tooltip target counts. [VERIFIED: `polygon.js`, `test-polygon-browser.R`, `test-polygon-interactivity.R`]

**How to avoid:** Keep one path per `group`; retain first valid source row and `_sourceIndex` behavior; store ring metadata privately and verify sanitized callback payloads. [VERIFIED: current renderer/interactivity tests]

### Pitfall 4: Confusing ggplot2 and SVG Rule Names

**What goes wrong:** ggplot2/grid names its choices `evenodd` and `winding`; SVG names its fill-rule values `evenodd` and `nonzero`. Passing `winding` literally as an SVG fill rule is not the documented SVG value. [CITED: ggplot2.tidyverse.org/reference/geom_polygon.html, stat.ethz.ch/R-manual/R-devel/library/grid/html/grid.path.html, developer.mozilla.org/en-US/docs/Web/SVG/Reference/Attribute/fill-rule]

**How to avoid:** Translate `evenodd` to `evenodd` and `winding` to `nonzero` if both ggplot2 rule values are carried into the renderer; keep non-subgroup ordinary polygons on their current behavior. The `winding` → `nonzero` mapping is an inference from the official definitions of grid winding and SVG nonzero fill, not a shared literal token; validate it with a focused winding fixture if that behavior is included. [INFERENCE from cited docs: ggplot2, R grid, and MDN] [VERIFIED: current ordinary polygon code]

### Pitfall 5: Publishing a Limitation from Incomplete Evidence

**What goes wrong:** The public docs already call ordinary `subgroup`/`rule` compound paths unsupported, but user decisions prohibit publishing a new limitation based on uncertainty alone. [VERIFIED: README.Rmd, vignette, diagnostics, CONTEXT.md D-08/D-11]

**How to avoid:** Update support text only after live comparison confirms the shipped behavior or a deliberate non-goal; regenerate README/help from source files. [VERIFIED: project instructions, CONTEXT.md]

### Pitfall 6: Repeating the Stale `geom_path()` Sorting Note

**What goes wrong:** Root `AGENTS.md` and `CLAUDE.md` carry an older note that `geom_path()` sorts by x; current `line.js` sorts only `geom_line` and preserves `geom_path()` row order. [VERIFIED: root instructions, `inst/htmlwidgets/modules/geoms/line.js`]

**How to avoid:** Exclude path ordering from Phase 61 and do not use that stale note as justification for polygon changes. [VERIFIED: CONTEXT.md evidence caution]

## Code Examples

### Minimal Single-Hole Fixture

```r
hole <- data.frame(
  ring = rep(c("outer", "inner"), each = 5),
  x = c(0, 4, 4, 0, 0, 1, 1, 3, 3, 1),
  y = c(0, 0, 4, 4, 0, 1, 3, 3, 1, 1)
)

reference <- ggplot2::ggplot(
  hole,
  ggplot2::aes(x, y, group = 1, subgroup = ring)
) +
  ggplot2::geom_polygon(
    rule = "evenodd",
    fill = "#79A7D3",
    colour = "#1B365D"
  )
```

This follows ggplot2's documented outer-ring/hole subgroup example; use the same plot for built-data inspection and the gg2d3 browser fixture. [CITED: ggplot2.tidyverse.org/reference/geom_polygon.html]

### Compound Path Construction Shape

```javascript
// Keep the polygon datum at group level; generate one closed subpath per ring.
const pathData = rings.map(ring => closedLine(ring)).join("");
const svgRule = rule === "winding" ? "nonzero" : "evenodd";

path
  .attr("d", pathData)
  .attr("fill-rule", svgRule);
```

Use the same ring/path-data contract in the zoom/update hook. D3's closed curve closes one point sequence, and SVG applies `fill-rule` across the path's subpaths. [CITED: d3js.org/d3-shape/curve, developer.mozilla.org/en-US/docs/Web/SVG/Reference/Attribute/fill-rule]

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Ordinary polygon renderer grouped all rows into one closed path and IR omitted `subgroup`/`rule`. | Keep this as the current baseline until the Phase 61 live comparison; a fix may encode one compound path per group, or the exact case may close as a verified non-issue. | Current repository at research date; Phase 61 pending. [VERIFIED: current source, CONTEXT.md] | Do not call the source-level gap a confirmed rendered regression until browser evidence exists. [VERIFIED: CONTEXT.md evidence caution] |
| Root instruction says `geom_path()` sorts points by x. | Current `line.js` preserves `geom_path()` order and sorts only `geom_line()` for numeric x. | Current code inspected 2026-10-01. [VERIFIED: `inst/htmlwidgets/modules/geoms/line.js`] | Treat the older limitation as stale and unrelated to Phase 61. [VERIFIED: current code, CONTEXT.md] |
| ggplot2/grid and SVG use different rule names for the non-zero winding fill algorithm. | Map ggplot2 `winding` to SVG `nonzero`; `evenodd` maps directly. | Documented in current official ggplot2/grid and SVG references. [CITED: ggplot2 reference, R grid path reference, MDN fill-rule] | Avoid emitting an invalid literal `fill-rule="winding"`. [CITED: MDN fill-rule] |

**Deprecated/outdated:** The `geom_path()` x-sorting note in root project instructions is stale against current source; do not repeat it as a current limitation. [VERIFIED: `inst/htmlwidgets/modules/geoms/line.js`]

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|

No assumed technical or package claims are used; current repository behavior is cited to repository files/tests and external behavior to official documentation. The live visual outcome remains an open evidence question, not an assumption. [VERIFIED: research sources and execution log]

## Resolution And Execution Gates

### Rule contract — PLANNING RESOLVED

The current ggplot2 `geom_polygon()` reference specifies `rule = "evenodd"` as the default and accepts exactly `"evenodd"` or `"winding"`. This phase's single donut fixture uses the explicit `evenodd` value; if the evidence-gated renderer branch is selected, carry and validate only these documented values. SVG names the corresponding fill rules `evenodd` and `nonzero`; mapping ggplot2 `winding` to SVG `nonzero` follows the official grid/SVG definitions and is a semantic mapping, not evidence about gg2d3 browser parity. No second geometry candidate or broader topology contract is authorized. [CITED: [ggplot2 `geom_polygon()` reference](https://ggplot2.tidyverse.org/reference/geom_polygon.html), [R grid `pathGrob()` / `grid.path()` reference](https://stat.ethz.ch/R-manual/R-devel/library/grid/html/grid.path.html), [MDN SVG `fill-rule`](https://developer.mozilla.org/en-US/docs/Web/SVG/Reference/Attribute/fill-rule)] [INFERENCE: `winding` maps to SVG `nonzero` from the cited definitions]

### Live donut parity — EMPIRICAL FACT EXECUTION-GATED

The live rendering result remains unobserved. Current source drops `subgroup` and the polygon `rule` before rendering, and the local Chromote probe failed with “Cannot find an available port”; neither source inspection nor skipped browser tests establish whether the exact donut visibly differs. [VERIFIED: `ir_layer_helpers.R`, `polygon.js`, `test-polygon-browser.R` run and Chromote probe]

**Execution disposition:** Plan 61-01 must run a strict, read-only Chromote preflight before any protected fixture, test, render-artifact, production, or documentation path is modified. The preflight uses `NOT_CRAN=true`, `GG2D3_BROWSER_VISUAL_SMOKE=true`, and `GG2D3_BROWSER_VISUAL_CI=true`, resolves Chrome through the existing `chromote::find_chrome()` / `CHROMOTE_CHROME` contract, creates a real `ChromoteSession`, and navigates to `about:blank` so launch and port binding are both exercised. If Chrome cannot launch and bind a port, record `browser_host_status: unavailable`, `browser_evidence: not_observed`, `classification: unresolved`, and the exact whitespace-normalized, single-line launch diagnostic in `observed_launch_error` inside the sole canonical record, `61-CLASSIFICATION.json`. Prove the protected path inventory and digests remain unchanged, then pause for recovery rather than treating the unavailable host as a successful closure. Recovery is actionable: configure `CHROMOTE_CHROME` to an accessible Chrome/Chromium binary or resume on a supported browser-capable runner, then rerun the same preflight. Only a fresh successful preflight may clear `observed_launch_error` to `null` and permit the evidence plan. A failed retry rewrites the current single-line diagnostic, re-proves no protected edits, and remains phase-blocking. [VERIFIED: current browser harness, `.github/workflows/browser-visual-smoke.yaml`, CONTEXT.md D-02, D-06, D-08]

After preflight succeeds, Plan 61-02 captures the exact one-hole fixture across the ggplot2 reference, built rows and rule, gg2d3 IR, and live SVG. Only that fresh, non-skipped evidence may set `browser_evidence: observed` and `classification: pending_human_review`. Later plans require an observed initial comparison and an approved final browser review. Do not assert parity or publish a limitation before that evidence exists. [VERIFIED: CONTEXT.md D-02, D-06, D-08, D-11]

### Canonical classification schema

`61-CLASSIFICATION.json` is the only machine-readable phase decision record. It contains each status key exactly once and rejects duplicate or contradictory entries before JSON decoding. Required fields include `schema_version`, `candidate`, `browser_host_status`, `browser_evidence`, `classification`, `observed_launch_error`, `initial_review_status`, `implementation_gate`, `final_browser_status`, `final_review_status`, `final_validation_status`, and `closeout_gate`, plus artifact paths/digests and exact human responses where their stages require them. `observed_launch_error` is `null` after a successful current preflight and the exact single-line launch diagnostic after a failed current preflight. Host unavailable always pairs with evidence `not_observed`, classification `unresolved`, closed implementation, and blocked closeout. Host available alone does not imply evidence observed; the reference/build/IR/live capture must succeed first. Interrupted or parallel writers must not create multiple status records: the gate uses a phase-local lock and atomic temporary-file rename for JSON and evidence metadata. [VERIFIED: cross-artifact contract and current browser harness]

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| R / Rscript | IR construction and testthat | Yes | 4.6.1; package minimum 4.1.0 | — [VERIFIED: local probe, `DESCRIPTION`] |
| ggplot2 | reference rendering and built-data fixture | Yes | 4.0.3 | — [VERIFIED: local probe] |
| D3.js bundle | browser renderer | Yes | 7.9.0, vendored | — [VERIFIED: local bundle header] |
| testthat | focused and full tests | Yes | 3.3.2 | — [VERIFIED: local probe] |
| chromote | live-browser polygon checks | Installed, but session unavailable | 0.5.1 | Run on an environment where Chrome can launch and bind a port; no such fallback was verified here. [VERIFIED: local probe, browser test skip output] |
| Chrome | live SVG and interaction inspection | Binary present; unusable through Chromote in this sandbox | 154.0.8037.92 | Set `CHROMOTE_CHROME` to an accessible binary or select the existing Ubuntu browser-capable runner, rerun the strict preflight, and continue only after a fresh pass. [VERIFIED: Chrome `--version`, Chromote launch error, browser workflow] |
| crosstalk | existing polygon linked-selection test | Yes | 1.2.2 | Existing optional skip semantics if unavailable elsewhere. [VERIFIED: local probe, `DESCRIPTION`] |

**Current environment blocker with an explicit recovery path:** Live browser inspection is blocked in this sandbox by Chromote startup failure, despite the Chrome executable and packages being present. Execution pauses at Plan 61-01 until `CHROMOTE_CHROME` points to an accessible browser or the plan is resumed on a browser-capable runner and the same strict preflight succeeds. The failed state is not a parity result and cannot close GEOM-01. [VERIFIED: local probe, focused browser test run, current browser workflow]

## Validation Architecture

Nyquist validation is enabled because `.planning/config.json` does not set `workflow.nyquist_validation` to `false`. [VERIFIED: `.planning/config.json`]

### Test Framework

| Property | Value |
|----------|-------|
| Framework | testthat 3.3.2, edition 3 [VERIFIED: local probe, `DESCRIPTION`] |
| Config file | `tests/testthat.R`; package declares testthat edition 3 [VERIFIED: repository files, `DESCRIPTION`] |
| Quick run command | `rtk Rscript --vanilla -e 'pkgload::load_all(quiet=TRUE); testthat::test_file("tests/testthat/test-polygon-ir.R")'` |
| Full suite command | `rtk Rscript --vanilla -e 'devtools::test()'` [VERIFIED: project instructions] |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| GEOM-01 | Built-data/IR/rule classification and selected one-hole closure | unit + browser/manual visual | `rtk Rscript --vanilla -e 'pkgload::load_all(quiet=TRUE); testthat::test_file("tests/testthat/test-polygon-ir.R")'` plus the live donut comparison | Yes; extend `test-polygon-ir.R` and `test-polygon-browser.R` if fix is selected. [VERIFIED: files, focused IR run] |
| GEOM-02 | One path datum retains tooltip/hover/brush/Crosstalk/facet/update behavior | unit + DOM/browser | `NOT_CRAN=true rtk Rscript --vanilla -e 'pkgload::load_all(quiet=TRUE); testthat::test_file("tests/testthat/test-polygon-browser.R")'` | Yes; renderer, interactivity, and browser files exist. [VERIFIED: repository files] |
| GEOM-03 | Source and generated docs accurately name support/non-goals | documentation build + manual review | `rtk Rscript --vanilla -e 'devtools::document(); devtools::build_readme()'` | Yes; `README.Rmd`, vignette, roxygen source, generated Rd, diagnostics exist. [VERIFIED: repository files, project instructions] |

**Observed baseline:** `test-polygon-ir.R` passed 146 checks; `test-polygon-renderer.R` passed 60; `test-polygon-interactivity.R` passed 54. `test-polygon-browser.R` discovered five tests and skipped all five because Chromote could not start Chrome (“Cannot find an available port”). [VERIFIED: test runs in this research session]

### Sampling Rate

- **Per task commit:** Run the touched polygon IR/renderer/interactivity file with testthat. [VERIFIED: existing focused files]
- **Per wave merge:** Run all four polygon-focused files; run browser tests on a host where Chromote starts successfully. [VERIFIED: existing test layout, local browser limitation]
- **Phase gate:** Full `devtools::test()`, docs regeneration, live ggplot2-vs-gg2d3 donut inspection, and affected interaction/update smoke before `$gsd-verify-work`. [VERIFIED: project workflow and CONTEXT.md D-05–D-07]

### Wave 0 Gaps

- No framework/config installation gap. Add the one-hole fixture and focused ring/rule assertions to the existing IR, renderer, and browser test files only if the mismatch is confirmed. [VERIFIED: current test files and focused runs]
- Run the read-only strict preflight first. On failure, configure `CHROMOTE_CHROME` or select a browser-capable runner, preserve the exact single-line failure in `61-CLASSIFICATION.json`, and rerun. A second failure remains unresolved and phase-blocking with protected paths unchanged. [VERIFIED: environment probe and browser harness]

## Security Domain

Security enforcement is enabled by default because `.planning/config.json` does not set `security_enforcement` to `false`. OWASP currently identifies ASVS 5.0.0 as the latest stable release; its current themes are used below rather than treating the legacy V2–V6 labels in older templates as v5 requirement IDs. [VERIFIED: `.planning/config.json`] [CITED: github.com/OWASP/ASVS, OWASP ASVS 5.0.0 CSV]

### Applicable ASVS Categories

| ASVS 5.0.0 Category | Applies | Standard Control |
|---------------------|---------|------------------|
| V1 Encoding and Sanitization | Yes | Keep `subgroup` as data/private geometry metadata; do not interpolate row values into HTML or executable JavaScript. Preserve existing underscore-field callback sanitization. [CITED: ASVS 5.0.0 CSV, OWASP XSS Prevention Cheat Sheet] [VERIFIED: events/tooltip/brush modules] |
| V2 Validation and Business Logic | Yes | Preserve finite coordinate/scale validation; validate/translate `rule` only from ggplot2's documented values (`evenodd`, `winding`). [CITED: ASVS 5.0.0 CSV, ggplot2 polygon reference] [VERIFIED: `polygon.js` finite-point filter] |
| V3 Web Frontend Security | Yes, narrowly | Use fixed SVG attribute names and existing DOM-safe data paths; do not introduce ring-key selectors or dynamic markup. [CITED: ASVS 5.0.0 CSV, OWASP XSS Prevention Cheat Sheet] |
| Authentication, session, authorization, API/service, and cryptography controls | No new surface in this phase | No auth/session/API/secret/cryptographic behavior is added by a local polygon IR/renderer change. [VERIFIED: CONTEXT.md, architecture/source files] |

### Known Threat Patterns for R + D3/SVG

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Malformed/non-finite ring coordinates producing invalid path data | Tampering | Retain existing point validity checks before path generation; do not add topology repair to this bounded feature. [VERIFIED: `polygon.js`] |
| User-controlled aesthetic/ring values reaching DOM markup or callbacks | Tampering | Use D3 attribute APIs with fixed attribute names; keep private ring metadata underscore-prefixed and verify existing callback sanitizers. [CITED: OWASP XSS Prevention Cheat Sheet] [VERIFIED: interaction modules/tests] |

## Sources

### Primary (HIGH confidence: repository behavior)

- `R/as_d3_ir.R`, `R/ir_layer_helpers.R` — built-layer conversion, retained aesthetics, and layer parameter collection.
- `inst/htmlwidgets/modules/geoms/polygon.js`, `inst/htmlwidgets/modules/geom-registry.js` — initial and zoom/update polygon path generation.
- `inst/htmlwidgets/modules/geom-contracts.js`, `events.js`, `brush.js`, `crosstalk.js`, `tooltip.js` — mark identity, private fields, and interaction selectors/sanitization.
- `tests/testthat/test-polygon-ir.R`, `test-polygon-renderer.R`, `test-polygon-interactivity.R`, `test-polygon-browser.R` — current polygon evidence and contracts.
- `README.Rmd`, `vignettes/gg2d3.Rmd`, `R/gg2d3.R`, `man/gg2d3.Rd`, `vignettes/d3-drawing-diagnostics.md` — current polygon support wording.

### Secondary (MEDIUM confidence: authoritative documentation fetched this session)

- [ggplot2 `geom_polygon()` reference](https://ggplot2.tidyverse.org/reference/geom_polygon.html) — `group`, `subgroup`, `rule`, and hole example. [CITED]
- [R grid `pathGrob()` / `grid.path()` reference](https://stat.ethz.ch/R-manual/R-devel/library/grid/html/grid.path.html) — separate subpaths and `winding`/`evenodd` rules. [CITED]
- [MDN SVG `fill-rule`](https://developer.mozilla.org/en-US/docs/Web/SVG/Reference/Attribute/fill-rule) — SVG values and their fill semantics. [CITED]
- [D3 curves](https://d3js.org/d3-shape/curve) and [D3 path](https://d3js.org/d3-path) — closed line generation and SVG path serialization. [CITED]
- [OWASP ASVS project](https://owasp.org/projects/asvs) and [ASVS 5.0.0 requirements](https://github.com/OWASP/ASVS/blob/v5.0.0/5.0/docs_en/OWASP_Application_Security_Verification_Standard_5.0.0_en.csv) — current version and security categories. [CITED]
- [OWASP Input Validation Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Input_Validation_Cheat_Sheet.html) and [XSS Prevention Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Cross_Site_Scripting_Prevention_Cheat_Sheet.html) — structured input validation and context-safe DOM output. [CITED]

### Tertiary (LOW confidence)

- None used.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — versions were checked in the local R environment, `DESCRIPTION`, and the vendored D3 header; no new package is recommended. [VERIFIED: local probes and repository files]
- Architecture: HIGH — current code and focused tests identify both initial and update path boundaries. [VERIFIED: repository source/tests]
- Pitfalls: MEDIUM — official docs establish the path/fill-rule semantics, but the actual single-hole browser result could not be inspected in this sandbox. [CITED: official docs] [VERIFIED: browser launch failure]

**Research date:** 2026-10-01
**Valid until:** 2026-10-31 for stable repository architecture; recheck official ggplot2/D3/OWASP docs if implementation occurs after this window. [VERIFIED: official documentation pages checked 2026-10-01]
