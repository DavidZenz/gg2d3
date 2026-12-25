# Phase 62: Architecture Cleanup And Release Handoff - Context

**Gathered:** 2026-12-23
**Status:** Ready for planning

<domain>
## Phase Boundary

Close v1.15 Release Confidence and Maintenance by extracting one duplicated sf responsibility (ARCH-01), checking the affected renderer and interaction contracts (ARCH-02), auditing ggplot2 compatibility (ARCH-03) and documenting the release candidate's readiness (REL-03). Stop at a reviewed candidate and evidence report, before merging or publishing. v1.15 identifies the milestone, not a package version bump.

</domain>

<decisions>
## Implementation Decisions

### Internal cleanup
- **D-01:** Extract the duplicated sf geometry collection from `as_d3_ir()`. Leave source-row and Crosstalk mapping in place.
- **D-02:** Share only accumulation of geometries for coordinate and per-panel bounds. Keep spatial layer and projected annotation preparation separate.
- **D-03:** Characterize the current behavior before extraction, then run the same assertions afterwards. Compare geometry collections, bounding boxes by panel, row identities and skipped geometries, including mixed spatial layers and annotations.
- **D-04:** Preserve existing behavior. Fix regressions introduced by extraction and track pre-existing sf defects separately.

### Compatibility and regression testing
- **D-05:** Audit ggplot2 compatibility using the existing tests and CI matrix. Document risks; do not expand compatibility testing speculatively.
- **D-06:** Reuse tests for mixed sf layers, facets, renderer selectors, tooltips, hover, click, brush, Crosstalk keys and sanitized public callback data. Add coverage only for gaps around the changed boundary.
- **D-07:** Keep private ggplot2 dependencies behind the existing wrappers. Document why each is needed and distinguish known fragility from new regressions.
- **D-08:** Fix reproducible new compatibility regressions within those wrappers and add focused tests. Defer broader redesign.

### Release validation
- **D-09:** Require the full local package suite, generated help, package build and `R CMD check`, pkgdown build and artifact inspection, and browser visual checks. Require green R-CMD-check, pkgdown and browser visual smoke workflows for the same candidate.
- **D-10:** No errors, package-check warnings, new test warnings or unexplained NOTEs. Explain accepted NOTEs and known test warnings. Phase 61 recorded one polar range fallback and 20 longitude/latitude `st_point_on_surface` warnings; compare causes, not just totals.
- **D-11:** Combine automated checks on rendered widgets with targeted human review of representative Cartesian plots, the sf map and tooltips, linked Crosstalk views and the polygon-hole example on the generated site.
- **D-12:** Document any environment-blocked local check and accept it only with equivalent strict, non-skipped CI evidence on the same commit. A skip is not a pass. Human review remains required.

### Release handoff
- **D-13:** Limit the v1.15 addition to `NEWS.md` to user-visible changes, including bounded polygon-hole support, rendering, documentation and relevant compatibility changes. Keep technical validation details internal.
- **D-14:** Consolidate evidence in one milestone ledger under `.planning/`, outside pkgdown. Record candidate SHA, commands, results, CI links, human review, accepted warnings and NOTEs, documented exceptions and residual risks.
- **D-15:** Report `READY` or `BLOCKED` with a mandatory checklist and evidence links. Approved exceptions meeting D-12 can coexist with readiness. Any unmet mandatory check blocks readiness.
- **D-16:** During execution, push a release-candidate branch and open a pull request for all three checks. Present the verdict and await approval before merging or publishing. No automatic version bump, release tag or CRAN submission.

### Agent discretion
Helper name, internal signature, fixture organization and ledger layout may follow existing conventions within these boundaries.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Scope and prior evidence
- `.planning/PROJECT.md`: Milestone goals and package constraints.
- `.planning/REQUIREMENTS.md`: ARCH-01 through ARCH-03 and REL-03.
- `.planning/ROADMAP.md`: Phase 62 dependencies and success criteria.
- `.planning/phases/59-release-hygiene-and-local-spatial-recovery/59-CONTEXT.md`: Spatial environment and release checks.
- `.planning/phases/60-pkgdown-visual-regression-depth/60-CONTEXT.md`: Generated site and human inspection commitments.
- `.planning/phases/61-bounded-geometry-polish-tranche/61-CONTEXT.md`: Limits on polygon-hole support.
- `.planning/phases/61-bounded-geometry-polish-tranche/61-VERIFICATION.md`: Prior test warnings and polygon verification baseline.

### Extraction and compatibility
- `R/as_d3_ir.R`: Repeated coordinate and panel geometry collection.
- `R/ir_layer_helpers.R`: Existing layer preparation and helper boundaries.
- `R/ggplot2_compat.R` and `tests/testthat/test-ggplot2-compat.R`: Private API wrappers and existing safeguards.
- `tests/testthat/test-sf-ir.R` and `tests/testthat/test-sf-annotations-ir.R`: Geometry, annotation and row alignment fixtures.
- `tests/testthat/test-sf-browser.R` and `tests/testthat/test-sf-annotations-browser.R`: Browser coverage for spatial layers.
- `inst/htmlwidgets/modules/geom-contracts.js` and `tests/testthat/test-renderer-wiring-contracts.R`: Selector and public callback contracts.
- `tests/testthat/test-polygon-browser.R` and `tests/testthat/test-polygon-interactivity.R`: Compound path and interaction regression checks.

### Release evidence
- `DESCRIPTION` and `NEWS.md`: Current package metadata and public development notes.
- `tools/spatial-preflight.R`: Spatial backend diagnostics before release tests.
- `tools/test-release.R`: Separate site and browser release checks.
- `tools/validate-pkgdown-site.R` and `tools/inspect-pkgdown-publication.R`: Generated artifact and publication inspection.
- `tools/release-tests/test-pkgdown-visual.R`: Visual checks on the built site.
- `.github/workflows/R-CMD-check.yaml`: Package check matrix.
- `.github/workflows/pkgdown.yaml`: PR build without deployment.
- `.github/workflows/browser-visual-smoke.yaml`: PR or manual browser run and artifacts.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- Both `sf_layer_ir_payload` and `sf_annotation_layer_ir_payload` feed `sf_coord_geometries` and `sf_panel_geometries`. Collect prepared geometry without merging the two producers.
- Use current testthat spatial fixtures and renderer contracts to observe the boundary. Keep private calls such as `ggplot2:::plot_theme` isolated.

### Established Patterns
- Preserve versioned IR, built-space positions, panel-specific scales and row identity. Do not expose private fields in callbacks.
- Run spatial preflight before release checks. Keep raw browser artifacts under ignored `test_output/`; reference evidence from the ledger.
- Package tests alone do not verify generated docs. Build the site before running its release checks.

### Integration Points
- Exercise both layer branches and their downstream bounds consumers. Verify interactions after rendering, not only the serialized IR.
- Use the PR event for all three workflows. A default-branch push can deploy pkgdown and does not trigger browser smoke. Record which revision was actually checked.

</code_context>

<specifics>
## Specific Ideas

For human review, prefer the Codex in-app browser. Check actual county names and numeric areas in map tooltips, a visible response in the second linked view, and an open polygon hole with solid outlines and no diagonal connecting rings. Include representative Cartesian plots and check for blank widgets.

</specifics>

<deferred>
## Deferred Ideas

Track pre-existing sf rendering defects separately. Broader IR or compatibility rewrites and general polygon topology repair remain outside this phase.

</deferred>

---

*Phase: 62-architecture-cleanup-and-release-handoff*
*Context gathered: 2026-12-23*
