# Phase 61: Bounded Geometry Polish Tranche - Context

**Gathered:** 2026-10-01
**Status:** Ready for planning

<domain>
## Phase Boundary

Select and close one evidence-backed, bounded geometry candidate without broadening gg2d3's public support contract. Start with a single interior-hole `geom_polygon()` case. Compare gg2d3 behavior with ggplot2 and existing tests before implementation. If a mismatch is reproduced, implement only when the change remains within the existing polygon IR/renderer boundary and preserves tooltip, hover, brush, Crosstalk, facet, and update-path contracts. A verified non-issue or explicit non-goal is also a valid closure; broad GIS topology repair, scale-factory refactors, and new interaction semantics remain out of scope.

</domain>

<decisions>
## Implementation Decisions

### Polygon Candidate Boundary
- **D-01:** Audit a polygon with one interior hole first. Do not expand this candidate into a general polygon topology audit.
- **D-02:** If the single-hole case matches ggplot2, record it as a verified non-issue and close the candidate. If it differs, consider a fix only when it stays within the existing polygon IR/renderer and preserves the existing interaction contract.

### Shared Boundaries And Interaction Contracts
- **D-03:** A shared scale or interaction change is eligible only when the behavior is isolated, has focused regression coverage, and does not alter shared contracts.
- **D-04:** Keep Phase 51's transformed rect/tile issue at the shared scale-factory boundary deferred unless new evidence proves a smaller isolated fix. If a candidate requires a broader shared-scale or interaction refactor, record the evidence and defer it.
- **D-05:** Add no new interaction semantics. Preserve tooltip, hover, brush, Crosstalk, facet, and update-path behavior for affected geoms.

### Evidence And Classification
- **D-06:** Classify candidates with a reproducible ggplot2 comparison and focused IR/renderer tests. For visually material changes, inspect the live SVG in a browser and smoke-test affected interactions; pixel-diff evidence is not required.
- **D-07:** Verify the interaction paths a geometry change can affect and rely on existing focused coverage for unrelated paths.
- **D-08:** If focused checks do not reproduce a mismatch, record a verified non-issue. Do not publish a limitation based on uncertainty alone; keep unresolved evidence gaps internal.

### Tranche Size And Documentation
- **D-09:** Keep one primary geometry candidate with its regression and documentation follow-ups. Prefer a bounded code fix when evidence justifies one, but do not force a patch; a verified non-issue or explicit non-goal can close the candidate under GEOM-01.
- **D-10:** Add a secondary item only when it is a directly related follow-up on the same geometry path; defer independent gaps.
- **D-11:** Make targeted updates to relevant public documentation and internal diagnostics, accurately naming confirmed behavior and adjacent non-goals. Do not perform a broad documentation refresh unless evidence identifies stale wording in those surfaces.

### Claude's Discretion
- Choose the smallest useful ggplot2 fixture and focused test locations, following existing built-data-versus-IR and renderer test patterns.
- Select which relevant public documentation surfaces require edits based on the eventual evidence, while satisfying GEOM-03.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Phase Scope And Requirements
- `.planning/ROADMAP.md` — Phase 61 goal, boundaries, and success criteria.
- `.planning/REQUIREMENTS.md` — GEOM-01 through GEOM-03, FUT-02, and explicit topology/non-goal boundaries.
- `.planning/PROJECT.md` — v1.15 milestone intent, previously shipped geometry polish, and deferred geometry candidates.

### Prior Classification And Evidence Decisions
- `.planning/milestones/v1.12-phases/51-geometry-edge-case-classification-and-polish/51-01-SUMMARY.md` — Why transformed rect/tile parity was classified at shared scale/axis semantics rather than fixed locally.
- `.planning/phases/60-pkgdown-visual-regression-depth/60-CONTEXT.md` — Browser artifact and DOM evidence patterns; full pixel-diff thresholds remain deferred.

### Polygon IR, Rendering, And Contracts
- `R/as_d3_ir.R` — ggplot2 built-layer to IR conversion boundary.
- `inst/htmlwidgets/modules/geoms/polygon.js` — Ordinary polygon rendering; current renderer closes one SVG path per group.
- `tests/testthat/test-polygon-ir.R` — Built-data versus IR classification, including subgroup/hole metadata, row order, groups, and facets.
- `tests/testthat/test-polygon-renderer.R` — Polygon renderer registration, closed-path, and styling contracts.
- `tests/testthat/test-polygon-interactivity.R` — Polygon interaction contract coverage.
- `tests/testthat/test-polygon-browser.R` — Browser-level polygon rendering evidence.
- `inst/htmlwidgets/modules/geoms/line.js` — Current line/path ordering behavior; `geom_path()` preserves row order while `geom_line()` sorts by x, so the older sorting limitation is stale.

### Documentation Surfaces
- `README.Rmd` — Source for the package README.
- `vignettes/gg2d3.Rmd` — Main public feature and support examples.
- `man/gg2d3.Rd` — Generated package help for the main widget entry point.
- `vignettes/d3-drawing-diagnostics.md` — Maintainer-facing support boundaries and known limitations.

No external specifications or ADRs apply; the planning requirements above are the scope authority.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `tests/testthat/test-polygon-ir.R` already compares `ggplot2::ggplot_build()` output with IR rows and checks order, group, panel, and style preservation.
- The existing polygon renderer and its renderer/interactivity/browser tests provide focused extension points without changing other geom families.

### Established Patterns
- Geometry classification compares ggplot2 built data directly with gg2d3 IR before attributing a discrepancy to the renderer.
- Polygon vertex order is preserved, and ordinary polygons render as one closed path per group.
- Existing subgroup fixtures show ggplot2 built data contains `subgroup` and the `evenodd` rule, while current IR does not carry those fields. This identifies a candidate boundary, but does not by itself establish the rendered browser mismatch this phase must classify.
- Phase 51 precedent keeps transformed rect/tile parity at the shared scale/axis boundary out of a local renderer fix unless a narrower fix is demonstrated.
- The repository's older `geom_path()` sorting limitation is not current behavior: the renderer preserves path row order and sorts `geom_line()` only.

### Integration Points
- Polygon extraction and IR fields are assembled in `R/as_d3_ir.R`; SVG geometry is drawn in `inst/htmlwidgets/modules/geoms/polygon.js`.
- Any chosen fix must preserve the existing public datum and interaction paths, with targeted tests and documentation aligned to confirmed behavior.

</code_context>

<specifics>
## Specific Ideas

- Start with a minimal donut polygon containing one interior hole; compare the ggplot2 reference, built data, gg2d3 IR, and rendered result.
- If parity is confirmed, close this candidate as a verified non-issue rather than expanding into broader topology cases.

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within Phase 61's scope. Broader GIS topology repair, independent geometry candidates, and broad scale/interaction refactors remain excluded by the phase boundary.

</deferred>

---

*Phase: 61-bounded-geometry-polish-tranche*
*Context gathered: 2026-10-01*
