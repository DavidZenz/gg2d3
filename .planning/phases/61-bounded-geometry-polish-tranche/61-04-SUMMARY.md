---
phase: 61-bounded-geometry-polish-tranche
plan: "04"
subsystem: rendering
tags: [geom-polygon, svg, geometry]
requires:
  - phase: 61-03
    provides: Bounded change authorization
provides: ["Independent polygon ring subpaths"]
affects: ["61-05"]
actuals: {tokens: 2425, tasks: 2, commits: 4}
tech-stack: {added: [], patterns: [polygon-local-contracts]}
key-files:
  created: ["tests/testthat/test-polygon-renderer.R"]
  modified: ["R/ir_layer_helpers.R","tests/testthat/test-polygon-ir.R","inst/htmlwidgets/modules/geoms/polygon.js",".planning/phases/61-bounded-geometry-polish-tranche/61-gate.R"]
key-decisions: ["Keep subgroup and rule for ordinary polygons only. Render ordered rings as one styled mark with a flat legacy datum or nested compound datum."]
requirements-completed: ["GEOM-01","GEOM-02"]
coverage:
  - id: D1
    description: "Independent polygon ring subpaths"
    requirement: GEOM-02
    verification:
      - kind: integration
        ref: "polygon-ir and polygon-renderer (4 and 5 red expectations respectively before fixes; 81 passing assertions after), 61-gate.R validate implementation"
        status: pass
    human_judgment: false
duration: 4min
completed: 2026-12-18
status: complete
---

# Phase 61 Plan 04: Independent polygon ring subpaths

**Keep subgroup and rule for ordinary polygons only. Render ordered rings as one styled mark with a flat legacy datum or nested compound datum.**

## Performance

4 min, 2 tasks, 5 files. Completed 2026-12-18 UTC.

## Accomplishments

- Independent polygon ring subpaths. Verified with polygon-ir and polygon-renderer (4 and 5 red expectations respectively before fixes; 81 passing assertions after), 61-gate.R validate implementation.

## Task Commits

- 5d2831f Reproduce IR loss
- 03e7053 Carry polygon metadata
- 06edbfc Reproduce bridging stroke
- 355c44a Close ring subpaths independently

## Decisions and Deviations

The renderer test file was absent, so the new test executes shipped modules in V8. The concurrent axis-label merge 8b6efa3 was verified independently using a clean git archive in Chromium: identical path and live PNG SHA-256 ca21e1065bc2fd3bd504a1a426296f6603b10a18774360ff6d988bdb3c967027. Pin the three merged file digests in the gate; ignore only test_local's scratch Rplots.pdf. Original protected baseline retained.

## Next Phase Readiness

Ready for Plan 61-05. Public documentation and phase closeout remain blocked until final review.
