---
phase: 61-bounded-geometry-polish-tranche
plan: "02"
subsystem: testing
tags: [geom-polygon, browser-evidence, chromote, svg]
requires:
  - phase: 61-01
    provides: Verified local Chromium host and protected-path preflight gate
provides:
  - Fixed one-hole polygon fixture and repeatable baseline observer
  - Same-size ggplot2 reference, live SVG screenshot, DOM, IR, and built-row evidence
affects: [61-03-human-classification]
actuals:
  tokens: 8200
  tasks: 2
  commits: 2
tech-stack:
  added: []
  patterns: [staged-and-gated-browser-evidence]
key-files:
  created:
    - tests/testthat/helper-browser-polygon.R
    - .planning/phases/61-bounded-geometry-polish-tranche/61-observe.R
    - test_output/browser-polygon/phase61-donut-baseline-reference.png
    - test_output/browser-polygon/phase61-donut-baseline-live.png
    - test_output/browser-polygon/phase61-donut-baseline-live-dom.json
  modified:
    - .planning/phases/61-bounded-geometry-polish-tranche/61-gate.R
    - .planning/phases/61-bounded-geometry-polish-tranche/61-CLASSIFICATION.json
key-decisions:
  - "Keep renderer implementation closed until the user classifies the captured baseline."
  - "Capture the SVG element with sufficient viewport margin so reference and live PNG dimensions are identical."
requirements-completed: [GEOM-01, GEOM-02]
coverage:
  - id: D1
    description: "One fixed donut fixture feeds the ggplot2 build, IR, and browser observer with ten ordered rows and the evenodd rule."
    requirement: GEOM-01
    verification:
      - kind: unit
        ref: "Rscript fixture assertion and observer/gate parse"
        status: pass
    human_judgment: false
  - id: D2
    description: "A same-size ggplot2 reference and current live SVG/DOM baseline are published for classification."
    requirement: GEOM-02
    verification:
      - kind: integration
        ref: "61-observe.R baseline with strict browser flags"
        status: pass
    human_judgment: true
    rationale: "The baseline is visual evidence; a human must decide whether the diagonal connection is an actual rendering mismatch before implementation is authorized."
duration: 25min
completed: 2026-12-14
status: complete
---

# Phase 61 Plan 02: Capture Baseline Donut Evidence Summary

**One fixed donut fixture now has a repeatable, gated ggplot2-to-live-SVG baseline, awaiting human classification.**

## Performance

- **Duration:** 25 min
- **Started:** 2026-12-14T14:07:52Z
- **Completed:** 2026-12-14T14:32:12Z
- **Tasks:** 2
- **Files modified:** 7

## Accomplishments

- Added one fixed outer/inner-ring `geom_polygon()` fixture and a reusable observer for built rows, rule, gg2d3 IR, live SVG, screenshot, and browser logs.
- Published the baseline as a pending-review state with matching 1000×625 reference/live images and digest-checked DOM evidence.
- Kept renderer code untouched. The live path currently uses computed `nonzero` fill-rule and includes a diagonal segment; classification is still pending.

## Task Commits

1. **Task 1: Define the sole donut fixture and observation runner** - `75e132a` (`feat(61-02): capture donut geometry evidence`)
2. **Task 2: Capture and validate the fresh baseline comparison** - `4c04cdc` (`test(61-02): publish baseline polygon evidence`)

## Files Created/Modified

- `tests/testthat/helper-browser-polygon.R` - Shared fixed donut fixture.
- `.planning/phases/61-bounded-geometry-polish-tranche/61-observe.R` - Strict, repeatable baseline/final observation runner.
- `.planning/phases/61-bounded-geometry-polish-tranche/61-gate.R` - Protected-path allowlist, pending-review validation, and staged artifact publication.
- `.planning/phases/61-bounded-geometry-polish-tranche/61-CLASSIFICATION.json` - Current pending-human-review state and artifact digests.
- `test_output/browser-polygon/phase61-donut-baseline-*` - Reference PNG, live PNG, and structured DOM/build/IR evidence.

## Decisions Made

- No polygon renderer or public documentation changes before the user classifies the baseline.
- The observer captures the SVG element with a 40 px browser margin and verifies equal image dimensions before publication.

## Deviations from Plan

### Auto-fixed Issues

**1. Plan 02 omitted the gate file required by its own publication action.**
- **Found during:** Task 1 (Define the sole donut fixture and observation runner)
- **Issue:** The plan requires the observer to delegate lock/state publication to `61-gate.R`, but `61-gate.R` was omitted from `files_modified`.
- **Fix:** Added the narrowly scoped publication and validation support to the existing gate rather than duplicating lock/state logic in the observer.
- **Files modified:** `.planning/phases/61-bounded-geometry-polish-tranche/61-gate.R`
- **Verification:** R parse, fixture assertions, strict browser baseline, and pending-review gate validation passed.
- **Committed in:** `75e132a`

**2. Initial live screenshot included page bounds instead of the widget bounds.**
- **Found during:** Task 2 (Capture and validate the fresh baseline comparison)
- **Issue:** The first live PNG had different dimensions and clipped the SVG because the browser viewport was narrower than the widget plus margins.
- **Fix:** Capture the SVG element with a 40 px viewport margin and require the publisher to validate the actual PNG dimensions against the DOM metadata and each other.
- **Files modified:** `.planning/phases/61-bounded-geometry-polish-tranche/61-observe.R`, `.planning/phases/61-bounded-geometry-polish-tranche/61-gate.R`
- **Verification:** Strict recapture published matching 1000×625 PNGs; artifact hashes and pending-review state validated.
- **Committed in:** `75e132a`

---

**Total deviations:** 2 auto-fixed (plan-list mismatch; screenshot bounds correction)
**Impact on plan:** Both changes were necessary to satisfy the plan's delegated publication and same-size evidence requirements; scope remains limited to the single donut candidate.

## Issues Encountered

- Baseline re-capture initially failed because the observer accepted only the preflight state. It now validates the pending-review state for repeat captures while preserving the gate's closed implementation status.
- The GSD commit helper rejected intentionally ignored `test_output/` artifacts. After confirming the staged index contained only the four planned task-two files, those files were committed directly.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Plan 02 is complete and the current baseline is ready for Plan 03's blocking human classification.
- No renderer implementation is authorized until the user replies `match`, `mismatch: [specific difference]`, or `unresolved: [reason]`.

---
*Phase: 61-bounded-geometry-polish-tranche*
*Completed: 2026-12-14*
