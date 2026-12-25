# Phase 62: Architecture Cleanup And Release Handoff - Research

**Researched:** 2026-12-24 | **Domain:** gg2d3 package internals and release evidence | **Confidence:** HIGH for checked-in contracts, unverified for future runs.

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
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
Internal names, fixtures and ledger format only.

### Deferred Ideas (OUT OF SCOPE)
Pre-existing sf rendering defects, general topology repair and broad rewrites. No publication.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Requirement | Evidence |
|---|---|---|
| REL-03 | Release-readiness evidence includes an updated package-check, generated-help, pkgdown artifact, browser visual, and residual-risk ledger for v1.15. | 03-04: artifact inspection, candidate checks and signed review |
| ARCH-01 | One additional high-risk `as_d3_ir()` or sf/source-data responsibility is extracted behind focused helpers with characterization tests. | 01: same fixtures on both sides of extraction |
| ARCH-02 | Renderer/interactivity contract tests cover any new or changed helper boundaries, selector behavior, and public payload shape. | 02: selectors, source keys, DOM events and public data |
| ARCH-03 | Private ggplot2 compatibility risks and helper boundaries are re-audited so release notes can distinguish known fragility from new regressions. | 02: wrapper inventory and regression decisions |
</phase_requirements>

## Summary

Keep both sf producers. Move only the duplicate accumulation into one internal, value-returning function and test the public output before touching it. Reuse the contract tests. Split local preparation from the PR handoff so a failed gate can be retried without losing the candidate identity.

## Standard Stack and Environment Availability

Local probe: R 4.6.2 in `/opt/homebrew/Cellar/r/4.6.2/bin` (R not on the original PATH), ggplot2 4.0.3, sf 1.1.2, geojsonsf 2.0.5, crosstalk 1.2.2, testthat 3.3.2, devtools 2.5.2, chromote 0.5.1 and pkgdown 2.2.0 load. Pandoc is visible to rmarkdown. Chromium executable exists at `/Applications/Chromium.app/Contents/MacOS/Chromium`. gh is installed. No added dependencies. Availability is not a successful browser launch, spatial exercise, gh login or check. R 4.1 / ggplot2 3.5.0 remains the CI floor; avoid newer syntax.

Planning probe: spatial-preflight.R passed. The unmodified converter produced global [0,0,14,15], A [0,0,3,4], B [10,10,14,15] and NULL for the unused panel. The A/A/B base with an unsupported collection at row 2 retained rows 1 and 3. Point annotations with fun.geometry = identity avoid two new longitude/latitude warnings and preserve these bounds. The installed sf startup message reports compiled GEOS 3.14.1 versus runtime 3.15.1; record this host distinction separately and investigate if checks are affected. These probes are not release evidence.

## Architecture Patterns

- `R/as_d3_ir.R:68-104` repeats the same guard, single sfc batch append and keyed panel concatenation inside lapply. Return the updated coordinate list and panel list from a pure helper in `R/sf_utils.R`. Only the caller rebinds enclosing state. Preserve each layer as the return value.
- `R/sf_utils.R:309-399` builds named per-layer panel lists from prepared rows and uses sfc slicing. Use the existing first-insert versus `c(existing, incoming)` distinction. Do not unlist, sort, coerce PANEL keys to list positions, or append individual sfg elements. `do.call(c, ...)` and `sf_bbox_values()` consume batches; `R/ir_facet_helpers.R:254` attaches panel bounds. A missing panel stays NULL, not a global bbox.
- `tests/testthat/test-sf-ir.R` already tests stacking and empty panels. `test-sf-annotations-ir.R` has the mixed bbox (0,-6,35,20). Add a single distinguishing mixed, faceted case with asymmetric extents. A bbox alone cannot catch reordered or duplicated geometries: compare ordered rows and per-panel sequences too.
- `tests/testthat/test-identity.R` tests reordered source keys. `helper-browser-contracts.R` drives actual hover, click, brush and Shiny callbacks. `test-sf-browser.R` asserts 5/2/0 marks and source rows, `test-sf-annotations-browser.R` verifies labels separately. Combine the two for the changed boundary without creating another harness.
- `R/ggplot2_compat.R` contains the sole direct triple-colon call in R, plot_theme, with NULL fallback. The other four wrappers handle element calculation, panel access, ranges and labels. Audit callers of panel_params and built data too; source grep cannot establish runtime compatibility.
- Runtime state: collection lists are local to one conversion. No persisted data key, service configuration, OS registration, secret, env var, serialized contract or external cache needs migration. Rebuild docs and use fresh, revision-specific evidence to avoid stale widgets.

## Don't Hand-Roll / Common Pitfalls

1. `tools/inspect-pkgdown-publication.R:34,77` checks and sources a removed helper. Both paths must point to `tools/release-tests/helper-pkgdown-site.R`, already used by the validator. Test the actual CLI with a valid site root and an incomplete separate root. Do not silently use local docs. Preserve prior NEWS anchors checked by the helper.
2. `tools/test-release.R all` runs outside package tests. It records counts under `test_output/test-reduction/` but exits nonzero only for failure/error. Inspect skipped rows, warnings and actual rendered outcomes. Strict site inspection requires both flags true. `test-pkgdown-visual.R` targets basic usage, sf and linked views, not the donut as a named region. Pair the existing polygon browser checks with manual review of the article.
3. All three workflows handle pull requests. The pkgdown deployment step excludes only PRs; neither dispatch it nor push the default branch. The browser job explicitly rejects skips, whereas a green pkgdown job alone does not exclude a classified skip. Verify logs, artifact names and contents, not badges. Browser package tests and release visual tests are different populations.
4. Distinguish PR head, base and actual checkout. PR checkout can be a merge commit. Record the tested SHA from checkout logs; prove exact same-commit exceptions by rechecking that checkout locally in an isolated clean export, not by equating different hashes. A new pushed commit invalidates previous evidence. Keep final ledger/summary commits local outside the frozen PR ref.
5. The local master was ahead of its tracking ref at planning. Check current base, history and scope before pushing the dedicated candidate branch. Do not include unrelated worktrees or generated output.

## Security Domain

Maintain ASVS L1, high blocking threshold. Preserve underscore-field removal and escaped default tooltips. Use only expected same-repository artifacts and run the local validator, never scripts from a downloaded site. Exclude credentials and raw logs from committed evidence. No new dependencies, permissions, workflow or deployment changes.

## Validation Architecture

testthat edition 3 via devtools/testthat on the project root. See 62-VALIDATION.md for exact environment and commands. Require positive assertion counts and no skipped critical coverage. Run the package suite separately from release tests. Preserve exact causes of backend failures. Mandatory human checks cannot be replaced by CI.

| Requirement | Fast proof | Full proof |
|---|---|---|
| ARCH-01 | Mixed IR before and after plus collector unit checks | Spatial suite, identities and complete package tests |
| ARCH-02 | Contract and identity filters | Strict sf/annotation browser cases and polygon checks |
| ARCH-03 | Existing ggplot2-compat tests and source inventory | All four matrix jobs plus focused reproduction only on regression |
| REL-03 | Inspector CLI + strict generated docs checks | Build/check, release suite, PR artifacts, explicit human verdict |

Wave 0: establish the characterization case before any extraction. No framework install or new test runner required.

## Sources and Confidence

Primary sources: the R helpers, test files and tools cited above, `vignettes/gg2d3.Rmd`, `.github/workflows/{R-CMD-check,pkgdown,browser-visual-smoke}.yaml`, `.Rbuildignore`, `DESCRIPTION` and Phase 61 verification. Assessed against this checkout and the local R installation. Candidate SHA, review results and GitHub workflow outcomes are intentionally unknown until execution.
