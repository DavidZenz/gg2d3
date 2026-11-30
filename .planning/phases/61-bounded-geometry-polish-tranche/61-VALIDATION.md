---
phase: 61
slug: bounded-geometry-polish-tranche
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-11-30
---

# Phase 61 — Validation Strategy

> Browser launch and port binding are a blocking precondition, not an optional evidence branch. This map uses the final task IDs and exact commands from plans 61-01 through 61-08.

## Test Infrastructure

| Property | Value |
|---|---|
| Framework | testthat 3.x, edition 3 |
| Config | `tests/testthat.R` |
| Browser harness | Existing `helper-browser-visual.R` and `helper-browser-contracts.R` with Chromote 0.5.1+ |
| Strict browser environment | `NOT_CRAN=true`, `GG2D3_BROWSER_VISUAL_SMOKE=true`, `GG2D3_BROWSER_VISUAL_CI=true` |
| Browser binary override | `CHROMOTE_CHROME` absolute path when automatic Chrome discovery is insufficient |
| Canonical state | `.planning/phases/61-bounded-geometry-polish-tranche/61-CLASSIFICATION.json` |
| Final-only bundle | `rtk Rscript --vanilla .planning/phases/61-bounded-geometry-polish-tranche/61-gate.R final-bundle` |
| New package install | None |

## Validation Lanes

**Host lane:** Plan 61-01 snapshots protected paths and attempts an actual Chromote session plus `about:blank` navigation. A failed launch records the exact single-line diagnostic, proves protected paths unchanged, and pauses for `CHROMOTE_CHROME` or runner recovery. The same preflight must freshly pass before Plan 61-02.

**Evidence lane:** Plans 61-02 and 61-03 compare the same one-hole fixture through ggplot2 reference, built rows/rule, IR, and live SVG, then require a blocking-human visual classification. Neither source inspection nor skipped browser tests establish parity.

**Conditional implementation lane:** Plans 61-04 and 61-05 change only the polygon IR/renderer/update boundary when the reviewed branch is `bounded_fix`. Verified non-issue and explicit deferral preserve production digests. Both `evenodd -> evenodd` and `winding -> nonzero` remain explicit source-backed mapping tests.

**Final browser lane:** Plans 61-06 and 61-07 run strict focused tests, publish separate final artifacts after the selected branch, and require blocking-human approval. Tooltip, hover, brush, Crosstalk, facets, representative payloads, and update behavior remain part of the affected contract.

**Final-only lane:** Plan 61-08 alone updates evidence-specific docs, regenerates README/help, runs the complete suite, rechecks already-reviewed browser artifact freshness without overwriting those artifacts, writes `61-VERIFICATION.md`, and derives closeout.

## Wave 0 Browser Host Gate

- [ ] Before any path under `R/`, `inst/htmlwidgets/`, `tests/`, `test_output/browser-polygon/`, `vignettes/`, `man/`, or the root README/NEWS files changes, capture path inventory and SHA-256 digests.
- [ ] Run the strict preflight with the exact Task 61-01-01 command. It must create a real `chromote::ChromoteSession`, bind its debugging port, and navigate to `about:blank`.
- [ ] On failure, set host unavailable, evidence not observed, classification unresolved, implementation closed, closeout blocked, and `observed_launch_error` to the exact whitespace-normalized single-line launch diagnostic in `61-CLASSIFICATION.json`.
- [ ] Prove the protected inventory and digests are unchanged on every failed attempt. Do not write fixture/test/render/production/doc paths and do not make public claims.
- [ ] Pause execution with actionable recovery: set `CHROMOTE_CHROME` to an accessible browser binary or select a browser-capable runner, then rerun the same preflight.
- [ ] A failed retry remains unresolved and phase-blocking. Only a fresh pass may set host available and `observed_launch_error` to `null`; host availability still does not count as observed geometry evidence.

## Evidence-Gated Unknowns

| Unknown | Current knowledge | Required resolution |
|---|---|---|
| Can Chromote launch and bind on the execution host? | Planning sandbox previously returned `Cannot find an available port`. | Plan 61-01 preflight, recovery handoff, and fresh successful retry. |
| Does the exact one-hole polygon visibly match ggplot2? | Empirically unobserved; source drops subgroup/rule but that does not prove browser appearance. | Plan 61-02 current artifact set and Plan 61-03 human comparison. |
| Which branch is permitted? | None until human review. | One strict classification tuple: verified non-issue, bounded fix, explicit deferral, or unresolved. |
| Do initial and updated paths agree? | Unknown for a compound ring representation. | Plans 61-04 and 61-05 focused tests, conditional on bounded fix. |
| Are affected interactions current after the branch? | Unknown until post-branch live run. | Plan 61-06 zero-skip strict browser result and Plan 61-07 approval. |
| Which docs wording is justified? | Depends on approved final evidence. | Plan 61-08 source-only targeted wording and final bundle. |

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat ref | Automated command | Manual gate / artifact | Status |
|---|---:|---:|---|---|---|---|---|
| 61-01-01 | 01 | 1 | GEOM-01, GEOM-02 | T-61-14, T-61-15, T-61-16 | `NOT_CRAN=true GG2D3_BROWSER_VISUAL_SMOKE=true GG2D3_BROWSER_VISUAL_CI=true rtk Rscript --vanilla .planning/phases/61-bounded-geometry-polish-tranche/61-gate.R preflight` | On failure: exact launch error, unchanged protected manifest, blocking recovery handoff | planned |
| 61-01-02 | 01 | 1 | GEOM-01 | T-61-14, T-61-15 | `rtk Rscript --vanilla .planning/phases/61-bounded-geometry-polish-tranche/61-gate.R validate preflight-passed` | Fresh recovered-host state; no protected drift | planned |
| 61-02-01 | 02 | 2 | GEOM-01 | T-61-17 | `rtk Rscript --vanilla -e 'source("tests/testthat/helper-browser-polygon.R"); p <- phase61_polygon_donut_plot(); b <- ggplot2::ggplot_build(p); stopifnot(nrow(b$data[[1]]) == 10L, identical(as.character(b$data[[1]]$subgroup), rep(c("outer", "inner"), each = 5L)), identical(b$plot$layers[[1]]$geom_params$rule, "evenodd"))'` | One fingerprinted fixture only | planned |
| 61-02-02 | 02 | 2 | GEOM-01, GEOM-02 | T-61-18, T-61-19 | `NOT_CRAN=true GG2D3_BROWSER_VISUAL_SMOKE=true GG2D3_BROWSER_VISUAL_CI=true rtk Rscript --vanilla .planning/phases/61-bounded-geometry-polish-tranche/61-observe.R baseline` | Fresh baseline reference/live/DOM; pending human review only | planned |
| 61-03-01 | 03 | 3 | GEOM-01 | T-61-20 | `rtk Rscript --vanilla .planning/phases/61-bounded-geometry-polish-tranche/61-gate.R validate pending-review` | Blocking-human match/mismatch/unresolved response | planned |
| 61-03-02 | 03 | 3 | GEOM-01 | T-61-21 | `rtk Rscript --vanilla .planning/phases/61-bounded-geometry-polish-tranche/61-gate.R validate implementation` | One allowed classification and derived gate | planned |
| 61-04-01 | 04 | 4 | GEOM-01, GEOM-02 | T-61-22 | `rtk Rscript --vanilla -e 'res <- testthat::test_local(filter="^(polygon-ir)$", stop_on_failure=FALSE); x <- as.data.frame(res); stopifnot(!any(x$failed > 0), !any(x$error)); status <- system2("Rscript", c("--vanilla", ".planning/phases/61-bounded-geometry-polish-tranche/61-gate.R", "validate", "implementation"), stdout="", stderr=""); stopifnot(identical(as.integer(status), 0L))'` | Conditional IR branch or unchanged production digests | planned |
| 61-04-02 | 04 | 4 | GEOM-01, GEOM-02 | T-61-22, T-61-23 | `rtk Rscript --vanilla -e 'res <- testthat::test_local(filter="^(polygon-renderer)$", stop_on_failure=FALSE); x <- as.data.frame(res); stopifnot(!any(x$failed > 0), !any(x$error)); status <- system2("Rscript", c("--vanilla", ".planning/phases/61-bounded-geometry-polish-tranche/61-gate.R", "validate", "implementation"), stdout="", stderr=""); stopifnot(identical(as.integer(status), 0L))'` | Both rule mappings; one path/datum per group | planned |
| 61-05-01 | 05 | 5 | GEOM-02 | T-61-24 | `rtk Rscript --vanilla -e 'res <- testthat::test_local(filter="^(polygon-renderer|zoom-path-datum)$", stop_on_failure=FALSE); x <- as.data.frame(res); stopifnot(!any(x$failed > 0), !any(x$error)); status <- system2("Rscript", c("--vanilla", ".planning/phases/61-bounded-geometry-polish-tranche/61-gate.R", "validate", "implementation"), stdout="", stderr=""); stopifnot(identical(as.integer(status), 0L))'` | Initial/update flat-or-nested parity | planned |
| 61-05-02 | 05 | 5 | GEOM-02 | T-61-25, T-61-26 | `rtk Rscript --vanilla -e 'res <- testthat::test_local(filter="^(polygon-interactivity|renderer-wiring-contracts)$", stop_on_failure=FALSE); x <- as.data.frame(res); stopifnot(!any(x$failed > 0), !any(x$error)); status <- system2("Rscript", c("--vanilla", ".planning/phases/61-bounded-geometry-polish-tranche/61-gate.R", "validate", "implementation-complete"), stdout="", stderr=""); stopifnot(identical(as.integer(status), 0L))'` | Existing selectors/public payload; authorization consumed only after pass | planned |
| 61-06-01 | 06 | 6 | GEOM-01, GEOM-02 | T-61-27, T-61-28, T-61-29 | `NOT_CRAN=true GG2D3_BROWSER_VISUAL_SMOKE=true GG2D3_BROWSER_VISUAL_CI=true rtk Rscript --vanilla -e 'res <- testthat::test_local(filter="^(polygon-ir|polygon-renderer|polygon-interactivity|zoom-path-datum|renderer-wiring-contracts|polygon-browser|cartesian-browser)$", stop_on_failure=FALSE); x <- as.data.frame(res); stopifnot(!any(x$failed > 0), !any(x$error), !any(x$skipped[grepl("browser", x$file)] > 0))'` | Zero-skip focused live interactions/facets/update | planned |
| 61-06-02 | 06 | 6 | GEOM-01, GEOM-02 | T-61-27, T-61-29 | `NOT_CRAN=true GG2D3_BROWSER_VISUAL_SMOKE=true GG2D3_BROWSER_VISUAL_CI=true rtk Rscript --vanilla .planning/phases/61-bounded-geometry-polish-tranche/61-observe.R final` | Separate fresh final reference/live/DOM artifacts | planned |
| 61-07-01 | 07 | 7 | GEOM-01, GEOM-02 | T-61-30 | `rtk Rscript --vanilla .planning/phases/61-bounded-geometry-polish-tranche/61-gate.R validate final-review-pending` | Blocking-human approved/issues/unresolved response | planned |
| 61-07-02 | 07 | 7 | GEOM-01, GEOM-02 | T-61-31 | `rtk Rscript --vanilla .planning/phases/61-bounded-geometry-polish-tranche/61-gate.R validate final-review` | Exact response and current final hashes | planned |
| 61-08-01 | 08 | 8 | GEOM-03 | T-61-32 | `rtk git diff --check HEAD -- README.Rmd vignettes/gg2d3.Rmd R/gg2d3.R vignettes/d3-drawing-diagnostics.md` | Four targeted source-doc sections only | planned |
| 61-08-02 | 08 | 8 | GEOM-01, GEOM-02, GEOM-03 | T-61-33 | `rtk Rscript --vanilla .planning/phases/61-bounded-geometry-polish-tranche/61-gate.R final-bundle` | Generated docs, full suite, reviewed browser freshness, `61-VERIFICATION.md` | planned |

Every command above is copied verbatim from its plan task. All R comparison operators are literal shell-quoted characters; no executable command contains an HTML entity.

## Canonical Classification Contract

`61-CLASSIFICATION.json` is the sole machine-readable decision record. `61-gate.R` rejects duplicate required keys before JSON decoding, obtains a phase-local lock, writes through atomic temporary-file rename, validates artifact hashes, and derives gates rather than trusting caller-supplied gate values.

Required singleton fields: `schema_version`, `candidate`, `browser_host_status`, `browser_evidence`, `classification`, `observed_launch_error`, `initial_review_status`, `initial_review_response`, `implementation_gate`, `final_browser_status`, `final_review_status`, `final_review_response`, `final_validation_status`, and `closeout_gate`, plus one baseline manifest and stage-specific artifact metadata.

| Stage | Host | Evidence | Classification | Launch error | Initial review | Implementation | Final browser | Final review | Final validation | Closeout |
|---|---|---|---|---|---|---|---|---|---|---|
| Preflight failed | unavailable | not_observed | unresolved | exact non-empty single line | not_started | closed | not_run | not_started | not_run | blocked |
| Preflight passed | available | not_observed | unresolved | null | not_started | closed | not_run | not_started | not_run | blocked |
| Baseline captured | available | observed | pending_human_review | null | pending | closed | not_run | not_started | not_run | blocked |
| Human-observed match | available | observed | verified_non_issue | null | match | closed | not_run | not_started | not_run | blocked |
| In-boundary mismatch | available | observed | bounded_fix | null | mismatch | open, then consumed | not_run | not_started | not_run | blocked |
| Out-of-boundary mismatch | available | observed | explicit_deferral | null | mismatch | closed | not_run | not_started | not_run | blocked |
| Ambiguous comparison | available | observed | unresolved | null | unresolved | closed | not_run | not_started | not_run | blocked |
| Final capture passed | available | observed | resolved branch | null | branch-consistent | closed or consumed | passed | pending | not_run | blocked |
| Final capture non-pass | available or unavailable | observed | resolved branch | current launch error only when unavailable | branch-consistent | closed or consumed | unavailable, skipped, or failed | not_started | not_run | blocked |
| Final review approved | available | observed | resolved branch | null | branch-consistent | closed or consumed | passed | approved | not_run | blocked |
| Final review not approved | available | observed | resolved branch | null | branch-consistent | closed or consumed | passed | issues or unresolved | not_run | blocked |
| Final bundle passed | available | observed | resolved branch | null | branch-consistent | closed or consumed | passed | approved | passed | open |
| Final bundle failed | available | observed | resolved branch | null | branch-consistent | closed or consumed | passed | approved | failed | blocked |

An initial `unresolved` result is terminal. Host availability never implies evidence observed. `observed_launch_error` is null whenever the current preflight/capture launch succeeded and contains exactly the current single-line launch diagnostic whenever it failed.

## Spec-Less Fallback Assumptions

| Requirement | Category | Planning status | Required handling |
|---|---|---|---|
| GEOM-01 | unclassified | FLAGGED UNTIL EXECUTION | Actual live evidence and human review must choose one allowed branch; no default classification. |
| GEOM-02 | idempotency | FLAGGED UNTIL EXECUTION | Repeating baseline/final observation atomically replaces one stage and preserves one canonical tuple. |
| GEOM-02 | concurrency | FLAGGED UNTIL EXECUTION | Lock plus atomic rename must prevent parallel/interrupted passing partial state. |
| GEOM-03 | empty | EXPLICIT FLAG | Exact valid two-ring evidence does not classify empty, single-element, or null ring input; docs and final verification must not imply support. |
| GEOM-03 | encoding | EXPLICIT FLAG | ASCII subgroup labels do not establish byte/code-point/grapheme/normalization semantics; no such public claim is permitted. |

## Multi-Source Coverage Audit

| Source | ID/item | Plan | Status |
|---|---|---|---|
| GOAL | Evidence-backed bounded geometry closure | 61-01 through 61-08 | COVERED |
| REQ | GEOM-01 | 61-01, 61-02, 61-03, 61-04, 61-06, 61-08 | COVERED |
| REQ | GEOM-02 | 61-01, 61-04, 61-05, 61-06, 61-08 | COVERED |
| REQ | GEOM-03 | 61-08 | COVERED |
| RESEARCH | Browser host preflight/recovery before protected edits | 61-01 | COVERED |
| RESEARCH | Canonical JSON schema and launch-error contract | 61-01 through 61-08 | COVERED |
| RESEARCH | Reference/build/IR/live comparison before implementation | 61-02, 61-03 | COVERED |
| RESEARCH | Both fill-rule mappings and initial/update parity | 61-04, 61-05 | COVERED, implementation-gated |
| RESEARCH | Existing interactions, facets, payloads, and update behavior | 61-05, 61-06 | COVERED |
| RESEARCH | Targeted source docs and final-only bundle | 61-08 | COVERED |
| CONTEXT | D-01 through D-11 | Actions across 61-01 through 61-08 | COVERED |

No deferred context idea, unrelated geometry candidate, shared-scale refactor, new interaction semantic, or general topology repair is scheduled.

## Manual-Only Verifications

| Behavior | Requirement | Why manual | Instructions |
|---|---|---|---|
| Initial exact donut comparison | GEOM-01 | Source/IR data cannot establish live visual parity. | Inspect baseline reference/live PNGs and DOM JSON; respond match, named mismatch, or unresolved. |
| Final post-branch rendering and interactions | GEOM-01, GEOM-02 | Current rendered appearance and branch-specific outcome require human judgment. | Inspect separate final reference/live PNGs and DOM JSON; respond approved, named issues, or unresolved. |

## Stop Conditions

- Preflight unavailable or retry failed: exact launch error recorded, protected paths unchanged, phase paused.
- Initial capture unavailable/incomplete/skipped: evidence not observed, classification unresolved, no implementation or public claim.
- Initial review missing/ambiguous/stale: unresolved terminal state.
- Implementation branch exceeds polygon IR/renderer/update boundary: explicit deferral, no broader change.
- Focused browser result unavailable/skipped/failed/stale: final review not started and closeout blocked.
- Final human review missing/issues/unresolved: docs and final bundle blocked.
- Docs generation, full suite, diff check, canonical state, or reviewed artifact freshness fails: final validation failed and closeout blocked.

## Validation Sign-Off

- [ ] Every final task ID and exact command matches its PLAN.md task.
- [ ] Browser preflight passes on the selected host before protected edits.
- [ ] Baseline and final dedicated browser runs are non-skipped and error-free.
- [ ] Initial and final human responses are non-empty and bound to current artifacts.
- [ ] Both ggplot2/SVG rule mappings and initial/update paths have focused coverage when the fix branch is selected.
- [ ] Final-only bundle passes without overwriting reviewed browser artifacts.
- [ ] `nyquist_compliant: true` is set only after final execution evidence exists.

**Approval:** pending

This strategy remains draft and non-Nyquist-compliant until execution closes the host, evidence, review, implementation/no-code, docs, and final-validation gates.
