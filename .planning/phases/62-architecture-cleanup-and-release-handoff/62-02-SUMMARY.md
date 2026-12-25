---
phase: 62-architecture-cleanup-and-release-handoff
plan: "02"
subsystem: testing
tags: [sf, ggplot2, browser, crosstalk]
requires:
  - phase: "62-01"
    provides: "Characterized mixed sf collection"
provides:
  - "Added a live point + label regression case with one skipped geometry, one unused panel and two populated panels."
  - "Audited five compatibility wrappers, their callers and direct built-layout assumptions in the release ledger."
affects: [release-readiness, gg2d3]
actuals:
  tokens: 2115
  tasks: 2
  commits: 2
tech-stack:
  added: []
  patterns: ["Keep the private plot_theme wrapper. Track same-row-ID brush collisions separately because the unchanged converter reproduces them."]
key-files:
  created: [".planning/phases/62-architecture-cleanup-and-release-handoff/62-RELEASE-READINESS.md"]
  modified: ["tests/testthat/test-sf-browser.R"]
key-decisions:
  - "Keep the private plot_theme wrapper. Track same-row-ID brush collisions separately because the unchanged converter reproduces them."
requirements-completed: [ARCH-02, ARCH-03]
coverage:
  - id: 62-02-D1
    description: "Mixed DOM and public callbacks"
    requirement: ARCH-02
    verification:
      - kind: automated_ui
        ref: "tests/testthat/test-sf-browser.R"
        status: pass
    human_judgment: false
  - id: 62-02-D2
    description: "Compatibility inventory and existing safeguards"
    requirement: ARCH-03
    verification:
      - kind: unit
        ref: "tests/testthat/test-ggplot2-compat.R"
        status: pass
    human_judgment: false
duration: 5min
completed: 2026-12-24
status: complete
---

# 62-02: Interaction and compatibility audit

**Real Chromium callbacks preserve both independent rows within each mixed facet when the source IDs differ.**

## Performance

Duration: 5 min. 2 tasks, 2 files.

## Accomplishments

- Added a live point + label regression case with one skipped geometry, one unused panel and two populated panels.
- Audited five compatibility wrappers, their callers and direct built-layout assumptions in the release ledger.

## Task Commits

1. `e28ece7` Verify selectors, event payloads, tooltip values and brush membership.
2. `1c84426` Record compatibility findings and pre-existing limitations.

## Files Created/Modified

- Created `.planning/phases/62-architecture-cleanup-and-release-handoff/62-RELEASE-READINESS.md`.
- Updated `tests/testthat/test-sf-browser.R`.

## Decisions Made

Keep the private plot_theme wrapper. Track same-row-ID brush collisions separately because the unchanged converter reproduces them.

## Verification

62-VALIDATION.md C3: 100 passes, 4 expected warnings. C4: 4 passes. Full: 1,105 passes across 42 files, no failures, errors or skips; one polar range fallback and 20 geographic anchor warnings. Verified the generated spatial-mixed-panels DOM summary shows counts [[1,1],[1,1],[0,0]] and each expected pair in its panel. CI matrix pending on the candidate.

## Deviations from Plan

None.

## Issues Encountered

Reversing annotation input alone did not give distinct IDs after ggplot2 built the facet panels. Both the unmodified cc9fc995 export and the current implementation reduced the full selection to the first mark for equal row_id values. Kept the two-row assertion and used a skipped source geometry to distinguish the IDs. The existing collision remains a separate follow-up under D-04.

## User Setup Required

None.

## Next Phase Readiness

Prepare the package and generated website. No release verdict until PR evidence and review.

## Self-Check: PASSED

Verified task commits, affected paths and observed results.
