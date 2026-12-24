---
phase: 62-architecture-cleanup-and-release-handoff
plan: "01"
subsystem: ir
tags: [sf, regression, facets]
requires:
  - phase: "61"
    provides: "Phase 61 verified rendering baseline"
provides:
  - "Characterized a mixed three-layer plot with two populated facets, one empty facet and an unsupported base row."
  - "Removed the duplicate collection code and checked ordered sfc batches, repeated keys 7 and 2, CRS and empty input."
affects: [release-readiness, gg2d3]
actuals:
  tokens: 1674
  tasks: 2
  commits: 2
tech-stack:
  added: []
  patterns: ["Keep per-layer sfc batches for plot bounds and concatenate by named PANEL for facet bounds. Preserve both producer and row mapping paths."]
key-files:
  created: ["tests/testthat/test-sf-aggregation.R"]
  modified: ["R/as_d3_ir.R","R/sf_utils.R"]
key-decisions:
  - "Keep per-layer sfc batches for plot bounds and concatenate by named PANEL for facet bounds. Preserve both producer and row mapping paths."
requirements-completed: [ARCH-01]
coverage:
  - id: 62-01-D1
    description: "Ordered mixed sf output and empty-panel behavior"
    requirement: ARCH-01
    verification:
      - kind: integration
        ref: "tests/testthat/test-sf-aggregation.R"
        status: pass
    human_judgment: false
  - id: 62-01-D2
    description: "Repeated non-contiguous keys and no-op on empty input"
    requirement: ARCH-01
    verification:
      - kind: unit
        ref: "tests/testthat/test-sf-aggregation.R"
        status: pass
    human_judgment: false
duration: 4min
completed: 2026-12-24
status: complete
---

# 62-01: Shared spatial geometry collection

**Both sf producers now feed one bounds collector without changing their public layer IR.**

## Performance

Duration: 4 min. 2 tasks, 3 files.

## Accomplishments

- Characterized a mixed three-layer plot with two populated facets, one empty facet and an unsupported base row.
- Removed the duplicate collection code and checked ordered sfc batches, repeated keys 7 and 2, CRS and empty input.

## Task Commits

1. `7ab5240` Characterize public IR on baseline cc9fc995ec94f69741ffbad62c5e3eeec76cdec9.
2. `005097c` Share the collector and add its direct test.

## Files Created/Modified

- Created `tests/testthat/test-sf-aggregation.R`.
- Updated `R/as_d3_ir.R`.
- Updated `R/sf_utils.R`.

## Decisions Made

Keep per-layer sfc batches for plot bounds and concatenate by named PANEL for facet bounds. Preserve both producer and row mapping paths.

## Verification

Spatial preflight passed. The strict devtools filters in 62-VALIDATION.md returned 173 passes before and 211 after including identity and collector tests. All 14 common cases had identical results, including the 19-assertion mixed fixture. Full suite: 1,084 passes, 0 failures/errors/skips; warnings unchanged (1 polar fallback, 20 longitude/latitude anchor warnings). Evidence: test_output/phase62/{before,after,wave1}.rds. No exported API or IR additions.

## Deviations from Plan

None.

## Issues Encountered

The initial sandbox run could not launch three Chromium sessions. The same strict filter passed with approved local port access; no exception needed.

## User Setup Required

None.

## Next Phase Readiness

62-02 can verify the mixed DOM and audit ggplot2 compatibility.

## Self-Check: PASSED

Verified task commits, affected paths and observed results.
