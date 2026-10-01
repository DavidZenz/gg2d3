---
phase: 61
slug: bounded-geometry-polish-tranche
# status lifecycle: draft (seeded by plan-phase) -> validated (set by validate-phase)
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-10-01
---

# Phase 61 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | testthat 3.x (R), edition 3 |
| **Config file** | `tests/testthat.R` |
| **Quick run command** | `rtk Rscript --vanilla -e 'pkgload::load_all(quiet=TRUE); testthat::test_file("tests/testthat/test-polygon-ir.R")'` |
| **Full suite command** | `rtk Rscript --vanilla -e 'devtools::test()'` |
| **Estimated runtime** | ~30 seconds focused; ~300 seconds full suite (estimates, full-suite timing not measured) |

---

## Sampling Rate

- **After every task commit:** Run the focused test file for the changed boundary.
- **After every plan wave:** Run all polygon IR, renderer, interactivity, and browser tests; run browser tests on a host where Chromote can launch Chrome and bind a port.
- **Before `/gsd-verify-work`:** Run the full test suite, regenerate help/README outputs, and complete the live ggplot2-versus-gg2d3 donut comparison.
- **Max feedback latency:** 30 seconds for focused unit tests; browser/manual validation is a separate gate.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 61-01-01 | 01 | 1 | GEOM-01 | — | N/A | browser-host gate + focused IR/browser | Branch-aware automated verification in `61-01-PLAN.md`: unavailable host must record `not_observed`/`unresolved`; observed path requires focused tests and zero browser skips | yes | pending |
| 61-01-02 | 01 | 1 | GEOM-01 | T-61-01 | Ring metadata stays private and does not enter public callback payloads | browser/manual | `NOT_CRAN=true rtk Rscript --vanilla -e 'pkgload::load_all(quiet=TRUE); testthat::test_file("tests/testthat/test-polygon-browser.R")'` | yes | pending |
| 61-02-01 | 02 | 2 | GEOM-01, GEOM-02 | T-61-01, T-61-02 | Validate supported rule values and preserve finite-coordinate filtering, datum sanitization, and one mark per group | integration | `rtk Rscript --vanilla -e 'pkgload::load_all(quiet=TRUE); testthat::test_file("tests/testthat/test-polygon-renderer.R"); testthat::test_file("tests/testthat/test-polygon-interactivity.R")'` | yes | pending |
| 61-03-01 | 03 | 3 | GEOM-03 | — | N/A | docs | `rtk Rscript --vanilla -e 'devtools::document(); devtools::build_readme()'` | yes | pending |

*Status: pending / green / red / flaky. Threat references are planning anchors for the active ASVS threat model; the planner should keep them aligned with each plan's `<threat_model>` block.*

---

## Wave 0 Requirements

- [x] Existing polygon IR, renderer, interaction, and browser test files cover the planned validation boundaries.
- [ ] **Blocking host setup:** provide a runtime where Chromote can launch Chrome and bind a port. Plan 61-01 probes this before editing fixtures/tests. If unavailable, it records `browser_host_status: unavailable`, `browser_evidence: not_observed`, and `classification: unresolved` without fixture, production, render-artifact, or documentation edits; stop the plan and phase. Keep `nyquist_compliant: false` until a fresh browser-capable run and human comparison complete.

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Compare the minimal one-hole polygon as rendered by ggplot2 and gg2d3 | GEOM-01 | Browser parity is visually material, and the current Chromote environment cannot launch Chrome | Render the same donut fixture through ggplot2 and gg2d3 in a browser-capable environment. Confirm whether the inner ring is a hole, inspect the generated SVG subpaths/fill rule, and record the outcome. If the browser check cannot run, preserve the no-edit `not_observed`/`unresolved` record and stop; do not claim parity, implement a speculative fix, publish a limitation, or close the phase. |
| Check affected polygon interactions after any renderer change | GEOM-02 | Hover/tooltip, brush, Crosstalk, facet, and zoom/update behavior require live DOM interaction evidence where affected | Exercise only the interaction paths touched by the change, verify one polygon mark per group and expected public source-row payloads, and compare facet/update behavior with the existing contract. |

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verification or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verification
- [ ] Wave 0 covers all missing references
- [ ] No watch-mode flags
- [ ] Focused feedback latency is within 30 seconds
- [ ] `nyquist_compliant: true` set in frontmatter after validation

**Approval:** pending

This strategy remains `status: draft` and `nyquist_compliant: false` until the phase plans execute and validation evidence is recorded.
