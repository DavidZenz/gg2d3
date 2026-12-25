# Phase 62: Architecture Cleanup And Release Handoff - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in 62-CONTEXT.md. This log preserves the alternatives considered.

**Date:** 2026-12-23
**Phase:** 62-architecture-cleanup-and-release-handoff
**Areas discussed:** Internal cleanup, Compatibility and regression testing, Release validation, Release handoff

---

## Internal cleanup

### D-01: Which responsibility should we extract from as_d3_ir()?

| Option | Description | Selected |
|--------|-------------|----------|
| sf geometry aggregation | Collect spatial geometries for bounds. | Yes |
| Source-data and Crosstalk mapping | Extract source-row and linked key mapping instead. |  |

**User's choice:** 1. sf geometry aggregation

**Notes:** Extract sf geometry aggregation.

### D-02: How far should we consolidate sf geometry handling?

| Option | Description | Selected |
|--------|-------------|----------|
| Shared geometry aggregation only | Share only collection for plot and panel bounds. | Yes |
| Shared sf layer processing | Combine more of spatial layer and annotation preparation. |  |

**User's choice:** 1. Shared geometry aggregation only

**Notes:** Share only geometry collection for coordinate and panel bounds; keep spatial layer and annotation preparation separate.

### D-03: How should we verify that the extraction preserves existing behavior?

| Option | Description | Selected |
|--------|-------------|----------|
| Before-and-after equivalence tests | Characterize output before extraction and compare afterwards. | Yes |
| Existing regression suite only | Rely on existing coverage without new characterization tests. |  |

**User's choice:** 1. Before-and-after equivalence tests

**Notes:** Add dedicated before-and-after equivalence tests for geometry collections, panel bounding boxes, row identities and skipped geometries, including mixed spatial layers and annotations.

### D-04: What should we do if equivalence tests uncover an existing sf rendering bug?

| Option | Description | Selected |
|--------|-------------|----------|
| Keep the refactor behavior-preserving | Fix only regressions introduced by extraction. | Yes |
| Fix confirmed existing bugs too | Also correct existing spatial defects during the refactor. |  |

**User's choice:** 1. Keep the refactor behavior-preserving

**Notes:** Preserve existing behavior, track existing bugs separately and fix only regressions introduced by the extraction.

---

## Compatibility and regression testing

### D-05: How extensively should we audit ggplot2 compatibility?

| Option | Description | Selected |
|--------|-------------|----------|
| Audit and strengthen existing safeguards | Add compatibility safeguards proactively. |  |
| Audit only | Document risk and add coverage only for a demonstrated regression. | Yes |

**User's choice:** 2. Audit only

**Notes:** Audit only: document existing risks without new compatibility tests unless a regression is discovered. Keep the existing CI matrix.

### D-06: How should we verify renderer and interactivity behavior after the sf refactor?

| Option | Description | Selected |
|--------|-------------|----------|
| Targeted regression coverage | Exercise the affected sf and interaction boundaries. | Yes |
| Broader renderer audit | Expand the review to unrelated renderer paths. |  |

**User's choice:** 1. Targeted regression coverage

**Notes:** Target mixed sf layers, facets, tooltips, hover, brush selection, Crosstalk keys, and public callback data. Reuse existing tests and fill only gaps related to the extraction.

### D-07: How should we handle existing private ggplot2 API dependencies?

| Option | Description | Selected |
|--------|-------------|----------|
| Document and retain | Explain and preserve the compatibility wrappers. | Yes |
| Replace where possible | Attempt to replace existing private APIs. |  |

**User's choice:** 1. Document and retain

**Notes:** Retain compatibility wrappers and document why private APIs are necessary, distinguishing known fragility from regressions.

### D-08: What should happen if the compatibility audit identifies a new regression?

| Option | Description | Selected |
|--------|-------------|----------|
| Fix and verify | Correct new regressions in the wrappers and add targeted tests. | Yes |
| Document and defer | Record new regressions for later work. |  |

**User's choice:** 1. Fix and verify

**Notes:** Fix reproducible new regressions within existing compatibility wrappers and add focused regression tests. Defer broader architectural changes.

---

## Release validation

### D-09: Which checks should be mandatory before declaring v1.15 release-ready?

| Option | Description | Selected |
|--------|-------------|----------|
| Local and GitHub Actions validation | Run the local checks and require all three CI workflows. | Yes |
| Local validation only | Use local results alone. |  |
| CI-first validation | Use CI as the primary release check. |  |

**User's choice:** 1. Local and GitHub Actions validation

**Notes:** Require the full local package suite, R CMD check, docs generation, pkgdown build and browser visuals, plus green R-CMD-check, pkgdown and browser visual smoke workflows on the release candidate.

### D-10: How strictly should we handle warnings and NOTEs?

| Option | Description | Selected |
|--------|-------------|----------|
| No new warnings or unexplained NOTEs | Block errors, package-check warnings, new test warnings and unexplained NOTEs. | Yes |
| Zero warnings everywhere | Eliminate all warnings and NOTEs. |  |
| Errors only block release | Treat only errors as blockers. |  |

**User's choice:** 1. No new warnings or unexplained NOTEs

**Notes:** No errors, R CMD check warnings, new test warnings or unexplained NOTEs. Document accepted NOTEs and existing test warnings (Phase 61: one polar range fallback and 20 st_point_on_surface warnings).

### D-11: How should we validate the generated pkgdown website visually?

| Option | Description | Selected |
|--------|-------------|----------|
| Automated checks plus targeted human review | Automate rendering checks and inspect representative widgets by hand. | Yes |
| Automated checks only | Rely on browser assertions and screenshots alone. |  |
| Comprehensive manual review | Inspect every interactive example in every published vignette. |  |

**User's choice:** 1. Automated checks plus targeted human review

**Notes:** Combine automated widget checks with targeted human review of representative Cartesian plots, the sf map and its tooltips, linked Crosstalk views and the new polygon-hole example.

### D-12: How should we handle release checks that cannot run locally because of Chromium, spatial dependencies, or other environment issues?

| Option | Description | Selected |
|--------|-------------|----------|
| Require successful local and CI checks | Resolve every local blocker before proceeding. |  |
| Allow documented local exceptions with CI proof | Document the local issue and require the equivalent strict check on the same commit. | Yes |
| Allow documented skips | Allow documented skips without equivalent proof. |  |

**User's choice:** 2. Allow documented local exceptions with CI proof

**Notes:** Allow documented local exceptions only if the equivalent strict CI check passes on the same commit. A skip alone never counts as success.

---

## Release handoff

### D-13: What should we include in NEWS.md for v1.15?

| Option | Description | Selected |
|--------|-------------|----------|
| User-facing changes only | Report user-visible changes in NEWS.md. | Yes |
| User-facing and maintenance changes | Include architecture, coverage and CI changes. |  |
| Comprehensive technical changelog | Include technical validation and limitations. |  |

**User's choice:** 1. User-facing changes only

**Notes:** User-facing changes only: polygon-hole support, rendering improvements, documentation and relevant compatibility changes. Keep technical validation details internal.

### D-14: Where should we maintain the detailed release-readiness evidence?

| Option | Description | Selected |
|--------|-------------|----------|
| Internal release ledger under .planning/ | Keep consolidated milestone evidence outside the public site. | Yes |
| Permanent RELEASE.md in the repository root | Keep a reusable checklist and history at the repository root. |  |
| Phase verification documents only | Leave evidence in separate phase reports. |  |

**User's choice:** 1. Internal release ledger under .planning/

**Notes:** Use one milestone-specific internal ledger under .planning/ for commands, results, CI run links, accepted warnings, documented exceptions and residual risks. Keep it off pkgdown.

### D-15: How should we present the final release-readiness assessment?

| Option | Description | Selected |
|--------|-------------|----------|
| Explicit verdict with evidence | Require a binary verdict with a checklist and links. | Yes |
| Three-level assessment | Allow READY WITH CAVEATS as a third outcome. |  |
| Descriptive report only | Give results without a verdict. |  |

**User's choice:** 1. Explicit verdict with evidence

**Notes:** Give an explicit READY or BLOCKED verdict with a mandatory checklist, evidence links, approved exceptions and remaining risks. Unmet mandatory checks block readiness.

### D-16: Where should Phase 62 stop?

| Option | Description | Selected |
|--------|-------------|----------|
| Validate through a pull request | Validate the candidate without deploying and wait for approval. | Yes |
| Push directly to the default branch | Deploy pkgdown on push and dispatch browser smoke separately. |  |
| Prepare locally only | Leave CI pending until a later push. |  |

**User's choice:** 1. Validate through a pull request

**Notes:** During execution push a release-candidate branch, validate through a pull request with all three workflows and assemble the readiness report. Await approval before merge or publication. No automatic version bump, tag or CRAN submission.

---

## Agent discretion

All sixteen choices were explicit. Implementation details remain open within the approved scope.

## Deferred Ideas

Track pre-existing sf rendering bugs separately if discovered. Broader architectural changes are outside Phase 62.
