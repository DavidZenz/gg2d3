---
phase: 61-bounded-geometry-polish-tranche
plan: "06"
subsystem: testing
tags: [geom-polygon, svg, geometry]
requires:
  - phase: 61-05
    provides: Verified polygon updates
provides: ["Strict browser comparison for the repaired donut"]
affects: ["61-07"]
actuals: {tokens: 13230, tasks: 2, commits: 2}
tech-stack: {added: [], patterns: [polygon-local-contracts]}
key-files:
  created: ["test_output/browser-polygon/phase61-donut-final-reference.png","test_output/browser-polygon/phase61-donut-final-live.png","test_output/browser-polygon/phase61-donut-final-live-dom.json"]
  modified: ["tests/testthat/test-polygon-browser.R",".planning/phases/61-bounded-geometry-polish-tranche/61-observe.R",".planning/phases/61-bounded-geometry-polish-tranche/61-gate.R",".planning/phases/61-bounded-geometry-polish-tranche/61-CLASSIFICATION.json"]
key-decisions: ["Chromium shows two closed subpaths in one mark, an empty center and no lower-left bridge before and after zoom."]
requirements-completed: ["GEOM-01","GEOM-02"]
coverage:
  - id: D1
    description: "Strict browser comparison for the repaired donut"
    requirement: GEOM-02
    verification:
      - kind: integration
        ref: "61-observe.R final (144 assertions, zero warnings, failures, errors or skips) and 61-gate.R validate final-review-pending"
        status: pass
    human_judgment: true
    rationale: "Final screenshot comparison requires explicit human approval."
duration: 6min
completed: 2026-12-18
status: complete
---

# Phase 61 Plan 06: Strict browser comparison for the repaired donut

**Chromium shows two closed subpaths in one mark, an empty center and no lower-left bridge before and after zoom.**

## Performance

6 min, 2 tasks, 7 files. Completed 2026-12-18 UTC.

## Accomplishments

- Strict browser comparison for the repaired donut. Verified with 61-observe.R final (144 assertions, zero warnings, failures, errors or skips) and 61-gate.R validate final-review-pending.

## Task Commits

- 28cd54c Test live fill, stroke and zoom behavior
- 16d8c4f Publish fresh reference, live PNG and structured comparison

## Decisions and Deviations

The IR test already used the shared fixture in 61-04. Only the zoom regression supplies a white panel rectangle because the zoom binding needs one; the screenshot uses the exact original theme_void fixture. Faceted tests confirmed keys row-1 and row-5, hover, tooltip, click, brush and zoom. Gate and observer required the final publication implementation. An initial count-type discrepancy rolled back publication; normalizing integer counts enabled a verified fresh run. The PNG still shows the existing axis title and sizing differences, outside this ring-only comparison. Await explicit human approval.

## Next Phase Readiness

Ready for Plan 61-07. Public documentation and phase closeout remain blocked until final review.
