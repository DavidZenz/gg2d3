---
phase: 61
slug: bounded-geometry-polish-tranche
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-10-01
---

# Phase 61 — Validation Strategy

> Validation is conditional on fresh browser evidence. This map is generated from the final task IDs in plans 61-01 through 61-05.

## Test Infrastructure

| Property | Value |
|---|---|
| Framework | testthat 3.x, edition 3 |
| Config | `tests/testthat.R` |
| Fast focused feedback | `rtk Rscript --vanilla -e 'pkgload::load_all(quiet=TRUE); testthat::test_file("tests/testthat/test-polygon-ir.R")'` |
| Final full suite | `rtk Rscript --vanilla -e 'pkgload::load_all(quiet=TRUE); devtools::test()'` |
| Browser test | `NOT_CRAN=true` with the existing Chromote polygon harness; zero skips required for evidence |
| New package install | None |

## Validation Lanes

**Fast focused feedback:** Plan 61-01 validates the one fixture's IR and live-browser harness; Plan 61-03 runs polygon IR, renderer, and update checks; Plan 61-04 runs polygon IR, renderer, interactivity, update, wiring, and browser checks. These checks localize regressions and do not replace the final bundle.

**Final-only bundle:** Plan 61-05 alone regenerates README/help, runs the complete `devtools::test()` suite, validates the zero-skip dedicated browser result, checks current human-reviewed artifact digests, and writes `61-VERIFICATION.md`. Do not run this combined bundle during fast task feedback or overwrite reviewed browser artifacts after approval.

## Wave 0 Requirements

- [ ] A browser-capable runtime must launch Chromote and bind its browser port before any protected implementation, test, fixture, render, or docs path is changed. The first task records the protected-path inventory and digests before its read-only probe.
- [ ] If the probe or any initial capture fails before all four evidence layers are observed, the task records `browser_evidence: not_observed` and `classification: unresolved`, verifies no protected path changed, publishes no protected artifact, and blocks every implementation, claim, and closeout task.
- [ ] Current research reports that Chromote could not bind a port in the planning sandbox. This is an environment observation, not parity evidence; arrange a browser-capable host before the evidence task.
- [x] R, ggplot2, testthat, Chromote, and the vendored D3 runtime already exist; no package install is planned.

## Evidence-Gated Unknowns

| Unknown | Current knowledge | Required resolution |
|---|---|---|
| Does the exact one-hole polygon visibly match ggplot2? | Not observed in the current research environment. Source/IR metadata does not answer the browser question. | Plan 61-01 captures the exact fixture; Plan 61-02 requires a human comparison. If unavailable or ambiguous, record unresolved and stop. |
| Which implementation branch is permitted? | Not selected; depends on current browser evidence and human review. | The singleton status matrix in `61-CLASSIFICATION.json` permits a fix only for an observed mismatch in the current polygon boundary. |
| Does winding map to a valid SVG rule? | The semantic mapping is `winding` to `nonzero`; this is not a browser-parity claim. | Plan 61-03 explicitly tests `evenodd` to `evenodd` and `winding` to `nonzero`; the live donut remains the one `evenodd` case. |
| Is the final rendering and interaction outcome current? | Not known until after the selected branch. | Plan 61-04 requires a fresh zero-skip browser run, current artifact digests, and non-empty human review. |
| Which docs wording is justified? | Depends on the approved final classification. | Plan 61-05 edits source docs only after the final review gate opens. |

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat ref | Test/check type | Automated command | Manual gate / artifact | Status |
|---|---:|---:|---|---|---|---|---|---|
| 61-01-01 | 01 | 1 | GEOM-01 | T-61-01, T-61-02 | Tracer, probe, no-edit baseline | `rtk Rscript --vanilla .planning/phases/61-bounded-geometry-polish-tranche/61-gate.R probe` | Current reference/live PNG and DOM JSON only on successful browser probe | planned |
| 61-01-02 | 01 | 1 | GEOM-01 | T-61-02, T-61-03 | Focused IR and browser fixture | `rtk Rscript --vanilla -e 'Sys.setenv(NOT_CRAN="true"); pkgload::load_all(quiet=TRUE); ir <- testthat::test_file("tests/testthat/test-polygon-ir.R"); br <- testthat::test_file("tests/testthat/test-polygon-browser.R"); i <- as.data.frame(ir); b <- as.data.frame(br); stopifnot(all(c("failed", "error") %in% names(i)), !any(i$failed > 0), !any(i$error), all(c("failed", "error", "skipped") %in% names(b)), !any(b$failed > 0), !any(b$error), !any(b$skipped > 0)); status <- system2("Rscript", c("--vanilla", ".planning/phases/61-bounded-geometry-polish-tranche/61-gate.R", "validate", "pending-review"), stdout="", stderr=""); stopifnot(identical(as.integer(status), 0L))'` | Browser file must have zero skips; same shared donut fixture | planned |
| 61-02-01 | 02 | 2 | GEOM-01 | T-61-04 | Human comparison checkpoint | `rtk Rscript --vanilla .planning/phases/61-bounded-geometry-polish-tranche/61-gate.R validate pending-review` | Human inspects current reference/live images and DOM; response must be non-empty | planned |
| 61-02-02 | 02 | 2 | GEOM-01 | T-61-05 | State-machine/gate validation | `rtk Rscript --vanilla .planning/phases/61-bounded-geometry-polish-tranche/61-gate.R validate implementation` | `61-CLASSIFICATION.json` singleton keys and allowed state tuple | planned |
| 61-03-01 | 03 | 3 | GEOM-01, GEOM-02 | T-61-06, T-61-07 | Focused IR and initial renderer | `rtk Rscript --vanilla -e 'pkgload::load_all(quiet=TRUE); a <- testthat::test_file("tests/testthat/test-polygon-ir.R"); b <- testthat::test_file("tests/testthat/test-polygon-renderer.R"); x <- as.data.frame(a); y <- as.data.frame(b); stopifnot(all(c("failed", "error") %in% names(x)), !any(x$failed > 0), !any(x$error), all(c("failed", "error") %in% names(y)), !any(y$failed > 0), !any(y$error)); status <- system2("Rscript", c("--vanilla", ".planning/phases/61-bounded-geometry-polish-tranche/61-gate.R", "validate", "implementation"), stdout="", stderr=""); stopifnot(identical(as.integer(status), 0L))'` | Explicit assertions for both rule mappings; code writes only with implementation gate open | planned |
| 61-03-02 | 03 | 3 | GEOM-02 | T-61-06, T-61-07 | Focused renderer/update | `rtk Rscript --vanilla -e 'pkgload::load_all(quiet=TRUE); a <- testthat::test_file("tests/testthat/test-polygon-renderer.R"); b <- testthat::test_file("tests/testthat/test-zoom-path-datum.R"); x <- as.data.frame(a); y <- as.data.frame(b); stopifnot(all(c("failed", "error") %in% names(x)), !any(x$failed > 0), !any(x$error), all(c("failed", "error") %in% names(y)), !any(y$failed > 0), !any(y$error)); status <- system2("Rscript", c("--vanilla", ".planning/phases/61-bounded-geometry-polish-tranche/61-gate.R", "validate", "implementation-complete"), stdout="", stderr=""); stopifnot(identical(as.integer(status), 0L))'` | Initial/update subpaths and existing flat single-ring datum; implementation authorization is consumed only after passing | planned |
| 61-04-01 | 04 | 4 | GEOM-01, GEOM-02 | T-61-09, T-61-10 | Focused polygon contracts and live browser capture | `rtk Rscript --vanilla -e 'Sys.setenv(NOT_CRAN="true"); pkgload::load_all(quiet=TRUE); paths <- c("tests/testthat/test-polygon-ir.R", "tests/testthat/test-polygon-renderer.R", "tests/testthat/test-polygon-interactivity.R", "tests/testthat/test-zoom-path-datum.R", "tests/testthat/test-renderer-wiring-contracts.R", "tests/testthat/test-polygon-browser.R"); results <- lapply(paths, testthat::test_file); frames <- lapply(results, as.data.frame); stopifnot(all(vapply(frames, function(x) all(c("failed", "error") %in% names(x)) && !any(x$failed > 0) && !any(x$error), logical(1)))); browser <- frames[[length(frames)]]; stopifnot("skipped" %in% names(browser), !any(browser$skipped > 0)); status <- system2("Rscript", c("--vanilla", ".planning/phases/61-bounded-geometry-polish-tranche/61-gate.R", "validate", "final-review-pending"), stdout="", stderr=""); stopifnot(identical(as.integer(status), 0L))'` | Dedicated browser results require zero skips, failures, and errors; writes fresh artifact hashes | planned |
| 61-04-02 | 04 | 4 | GEOM-01, GEOM-02 | T-61-09, T-61-11 | Final human browser review | `rtk Rscript --vanilla .planning/phases/61-bounded-geometry-polish-tranche/61-gate.R validate final-review` | Non-empty response plus current artifact paths/digests; issues or unresolved block docs and closeout | planned |
| 61-05-01 | 05 | 5 | GEOM-03 | T-61-12 | Targeted source-doc review | `rtk git diff --check` | Compare only changed polygon paragraphs to approved classification and adjacent non-goals | planned |
| 61-05-02 | 05 | 5 | GEOM-01, GEOM-02, GEOM-03 | T-61-13 | Final-only full suite/docs/browser freshness bundle | `rtk Rscript --vanilla -e 'pkgload::load_all(quiet=TRUE); devtools::document(); devtools::build_readme(); devtools::test()'`; after recording the report, `rtk Rscript --vanilla .planning/phases/61-bounded-geometry-polish-tranche/61-gate.R record-final-validation` and `rtk Rscript --vanilla .planning/phases/61-bounded-geometry-polish-tranche/61-gate.R validate closeout` | `61-VERIFICATION.md`; preserve already reviewed browser artifacts and recheck their current hashes | planned |

## Allowed Classification States

The only machine-readable decision source is `.planning/phases/61-bounded-geometry-polish-tranche/61-CLASSIFICATION.json`. `61-gate.R` must reject duplicate status keys before parsing and enforce these combinations:

| Stage | Browser host | Browser evidence | Classification | Initial review | Final browser status | Implementation gate | Final review | Final validation | Closeout gate |
|---|---|---|---|---|---|---|---|---|---|
| Initial probe or capture unavailable | unavailable or available | not_observed | unresolved | not_started | not_run | closed | not_started | not_run | blocked |
| Capture ready for initial review | available | observed | pending_human_review | pending | not_run | closed | not_started | not_run | blocked |
| Initial comparison matches | available | observed | verified_non_issue | match | not_run | closed | not_started | not_run | blocked |
| Observed local mismatch | available | observed | bounded_fix | mismatch | not_run | open | not_started | not_run | blocked |
| Observed mismatch outside boundary | available | observed | explicit_deferral | mismatch | not_run | closed | not_started | not_run | blocked |
| Human cannot judge observed comparison | available | observed | unresolved | unresolved | not_run | closed | not_started | not_run | blocked |
| Final capture ready for review | available | observed | verified_non_issue / bounded_fix / explicit_deferral | match / mismatch / mismatch | passed | closed / consumed / closed | pending | not_run | blocked |
| Final review approved | available | observed | verified_non_issue / bounded_fix / explicit_deferral | match / mismatch / mismatch | passed | closed / consumed / closed | approved | not_run | blocked |
| Final capture unavailable | available | observed | verified_non_issue / bounded_fix / explicit_deferral | match / mismatch / mismatch | unavailable | closed / consumed / closed | not_started | not_run | blocked |
| Final browser check skipped | available | observed | verified_non_issue / bounded_fix / explicit_deferral | match / mismatch / mismatch | skipped | closed / consumed / closed | not_started | not_run | blocked |
| Final browser check failed | available | observed | verified_non_issue / bounded_fix / explicit_deferral | match / mismatch / mismatch | failed | closed / consumed / closed | not_started | not_run | blocked |
| Final review has issues | available | observed | verified_non_issue / bounded_fix / explicit_deferral | match / mismatch / mismatch | passed | closed / consumed / closed | issues | not_run | blocked |
| Final review is unresolved | available | observed | verified_non_issue / bounded_fix / explicit_deferral | match / mismatch / mismatch | passed | closed / consumed / closed | unresolved | not_run | blocked |
| Final-only validation fails | available | observed | verified_non_issue / bounded_fix / explicit_deferral | match / mismatch / mismatch | passed | closed / consumed / closed | approved | failed | blocked |
| Final-only validation passes | available | observed | verified_non_issue / bounded_fix / explicit_deferral | match / mismatch / mismatch | passed | closed / consumed / closed | approved | passed | open |

Every status key occurs exactly once: `browser_host_status`, `browser_evidence`, `classification`, `initial_review_status`, `final_browser_status`, `final_review_status`, `implementation_gate`, `final_validation_status`, and `closeout_gate`. No wildcard, omitted value, duplicate key, or free-form status is accepted. The accepted enum values are closed sets: host `available|unavailable`; browser evidence `observed|not_observed`; classification `pending_human_review|verified_non_issue|bounded_fix|explicit_deferral|unresolved`; initial review `not_started|pending|match|mismatch|unresolved`; final browser `not_run|passed|unavailable|skipped|failed`; implementation gate `closed|open|consumed`; final review `not_started|pending|approved|issues|unresolved`; final validation `not_run|passed|failed`; closeout `blocked|open`. The exact initial tuples are: (unavailable, not_observed, unresolved, not_started, not_run, not_started, closed, not_run, blocked); (available, not_observed, unresolved, not_started, not_run, not_started, closed, not_run, blocked); (available, observed, pending_human_review, pending, not_run, not_started, closed, not_run, blocked); (available, observed, verified_non_issue, match, not_run, not_started, closed, not_run, blocked); (available, observed, bounded_fix, mismatch, not_run, not_started, open, not_run, blocked); (available, observed, explicit_deferral, mismatch, not_run, not_started, closed, not_run, blocked); and (available, observed, unresolved, unresolved, not_run, not_started, closed, not_run, blocked), in the column order shown above. Only these resolved branch triples may proceed after Plan 61-03: (verified_non_issue, match, closed), (bounded_fix, mismatch, consumed), and (explicit_deferral, mismatch, closed). For each, before a final browser run the remaining statuses are exactly (final_browser_status=not_run, final_review_status=not_started, final_validation_status=not_run, closeout_gate=blocked). A fresh zero-skip, zero-failure, zero-error run changes these to (passed, pending, not_run, blocked); a non-empty human response changes review to exactly one of `approved`, `issues`, or `unresolved`, while the other three values remain (passed, not_run, blocked). A missing or non-passing final browser run uses exactly one of `unavailable`, `skipped`, or `failed` and leaves review `not_started`, validation `not_run`, and closeout `blocked`. Only the `approved` transition may run final validation; its exact outcomes are `(approved, failed, blocked)` on bundle failure or `(approved, passed, open)` on success. Any initial `unresolved` result is terminal: no downstream implementation, public claims, final review, or closeout transition is allowed. The gate utility rejects duplicate status keys before JSON decoding, enforces these exact tuples/transitions, derives gates rather than trusting them, and verifies artifact freshness and the non-empty human response before any approval transition.

## Multi-Source Coverage Audit

| Source | ID/item | Plan | Status |
|---|---|---|---|
| GOAL | Select and close evidence-backed geometry polish within bounded support | 61-01 through 61-05 | COVERED |
| REQ | GEOM-01 | 61-01, 61-02, 61-03, 61-05 | COVERED |
| REQ | GEOM-02 | 61-03, 61-04, 61-05 | COVERED |
| REQ | GEOM-03 | 61-05 | COVERED |
| RESEARCH | Compare the exact hole candidate through reference/build/IR/live SVG | 61-01 | COVERED |
| RESEARCH | Host failure no-edit proof and execution-gated browser runtime | 61-01 | COVERED |
| RESEARCH | Both ggplot2/SVG rule mappings and matching initial/update geometry | 61-03 | COVERED, implementation-gated |
| RESEARCH | Keep one path/datum per group and private renderer geometry | 61-03, 61-04 | COVERED |
| RESEARCH | Preserve tooltip, hover, brush, Crosstalk, facet, and update paths | 61-03, 61-04 | COVERED |
| RESEARCH | Evidence-specific source docs and generated outputs | 61-05 | COVERED, review-gated |
| RESEARCH | No new dependencies or unrelated geometry/scale/interaction work | All plans | COVERED as scope boundary |
| CONTEXT | D-01 through D-11 | Task actions in plans 61-01 through 61-05 | COVERED |

No deferred context idea is included. Research's empirical browser question stays unknown until execution; the winding mapping is treated as a source-backed semantic mapping and is not represented as observed browser parity.

## Manual-Only Verifications

| Behavior | Requirement | Why manual | Instructions |
|---|---|---|---|
| Initial ggplot2-versus-gg2d3 donut comparison | GEOM-01 | Visual parity cannot be established by source or IR checks alone. | Inspect the current reference PNG, live PNG, and DOM JSON. Record match, observed mismatch with a named difference, or unresolved with a reason. |
| Final rendered polygon and interaction review | GEOM-01, GEOM-02 | Human review is required for the current live rendering; automated tests cover interaction wiring and payload structure. | Inspect current final artifacts; confirm the branch-specific render and existing interactions. Record a non-empty approval or concrete issue/unresolved reason with current artifact references. |

## Stop Conditions

- Initial browser unavailable or skipped: unresolved classification, no protected-path writes, no implementation or public claims, phase blocked.
- Initial response absent or ambiguous: implementation gate closed and closeout blocked.
- Final browser unavailable, skipped, failed, stale, or unreviewed: final review cannot approve; docs/closeout remain blocked.
- Final human response missing or non-approved: closeout gate remains blocked.
- Documentation generation or full package suite fails: `61-VERIFICATION.md` remains incomplete.

## Validation Sign-Off

- [ ] Every final task ID appears in the per-task map with an automated command and any required manual gate.
- [ ] Browser runtime is available and the Wave 0 probe passes.
- [ ] The dedicated final browser run has zero skips, failures, and errors.
- [ ] Final response is non-empty and approved against current artifact hashes.
- [ ] The full-suite/docs/browser-freshness bundle passes only at final closeout.
- [ ] `nyquist_compliant: true` is set only after validation evidence is complete.

**Approval:** pending

This validation strategy remains draft and non-Nyquist-compliant until execution closes every required gate.
