---
phase: 62-architecture-cleanup-and-release-handoff
plan: "03"
subsystem: release
tags: [pkgdown, testthat, Chromium, release-evidence]
requires:
  - phase: "62-02"
    provides: "Mixed sf regression coverage and compatibility audit"
provides:
  - "Repaired CLI helper discovery and isolated explicit artifact roots. The complete-site and missing-file CLI cases both ran."
  - "Documented one-hole polygons and the article examples, verified generated help and repaired the maintainer pointer."
  - "Rehearsed package, website and browser gates from a fresh 9ea57dd export. Recorded evidence and warning causes in the internal ledger."
affects: [release-readiness, gg2d3]
actuals:
  tokens: 4566
  tasks: 2
  commits: 5
tech-stack:
  added: []
  patterns: ["Only correctly generated, independently validated content qualifies as evidence. Scale screenshots without resizing the article viewport. No deployment or version change."]
key-files:
  created: []
  modified: ["tools/inspect-pkgdown-publication.R","tools/release-tests/helper-pkgdown-site.R","tools/release-tests/test-pkgdown-site.R","NEWS.md","tools/release-tests/helper-browser-visual.R","tools/release-tests/test-pkgdown-visual.R","README.Rmd","README.md",".planning/phases/62-architecture-cleanup-and-release-handoff/62-RELEASE-READINESS.md"]
key-decisions:
  - "Only correctly generated, independently validated content qualifies as evidence. Scale screenshots without resizing the article viewport. No deployment or version change."
requirements-completed: []
coverage:
  - id: 62-03-D1
    description: "Strict CLI and missing-artifact regression"
    requirement: REL-03
    verification:
      - kind: integration
        ref: "tools/release-tests/test-pkgdown-site.R"
        status: pass
    human_judgment: false
  - id: 62-03-D2
    description: "Complete package, site, visual and build rehearsal"
    requirement: REL-03
    verification:
      - kind: integration
        ref: ".planning/phases/62-architecture-cleanup-and-release-handoff/62-RELEASE-READINESS.md#local-rehearsal-provisional"
        status: pass
    human_judgment: false
duration: 23min
completed: 2026-12-24
status: complete
---

# 62-03: Local release rehearsal

**A partial site can no longer pass by borrowing local files, and the fresh full-page visual captures the end of the article.**

## Performance

Duration: 23 min. 2 tasks, 9 files.

## Accomplishments

- Repaired CLI helper discovery and isolated explicit artifact roots. The complete-site and missing-file CLI cases both ran.
- Documented one-hole polygons and the article examples, verified generated help and repaired the maintainer pointer.
- Rehearsed package, website and browser gates from a fresh 9ea57dd export. Recorded evidence and warning causes in the internal ledger.

## Task Commits

1. `28786a9` Repair inspector and test complete and partial site roots.
2. `bef29db` Document the single-hole rendering and article examples.
3. `deff1b0` Prevent tall Chromium captures repeating the top of the article.
4. `9ea57dd` Keep the runbook in GitHub and correct its generated homepage link.
5. `93824df` Record the revised local rehearsal and evidence.

## Files Created/Modified

- Updated `tools/inspect-pkgdown-publication.R`.
- Updated `tools/release-tests/helper-pkgdown-site.R`.
- Updated `tools/release-tests/test-pkgdown-site.R`.
- Updated `NEWS.md`.
- Updated `tools/release-tests/helper-browser-visual.R`.
- Updated `tools/release-tests/test-pkgdown-visual.R`.
- Updated `README.Rmd`.
- Updated `README.md`.
- Updated `.planning/phases/62-architecture-cleanup-and-release-handoff/62-RELEASE-READINESS.md`.

## Decisions Made

Only correctly generated, independently validated content qualifies as evidence. Scale screenshots without resizing the article viewport. No deployment or version change.

## Verification

9ea57dd5499265f72cd429e86f602b2d25d9eb98: full 131 cases / 1,105 assertions; standalone site 12 / 86; full release 17 / 276. No failures, errors or skips. Known test warnings: 21 package, three release. All 50 widgets rendered without blank SVGs. Rebuilt help and README match. Both vignettes are included in the tarball. R CMD check --no-manual: zero errors and warnings and the explained ggplot2:::plot_theme NOTE. See 62-RELEASE-READINESS.md for commands, evidence links and limits.

## Deviations from Plan

1. **[Rule 1 - bug] Truncated visual evidence.** Task 2: the first tall PNG repeated at 16,384 px. Updated helper-browser-visual.R and test-pkgdown-visual.R to cap capture scale, check dimensions and preserve document proportions. The result matched the independently inspected full-page trial through the footer; 28 assertions passed (deff1b0).
2. **[Rule 1 - bug] Broken generated homepage link.** Task 2: pkgdown rewrote the only relative diagnostics link to a missing page. Updated README.Rmd and its generated output to point to GitHub, with regression coverage in test-pkgdown-site.R. All generated relative links now resolve and the diagnostics article remains unpublished (9ea57dd).

**Total deviations:** Two scoped release-evidence fixes. No new dependencies or runtime changes.

## Issues Encountered

Allowed local Chromium ports and package-metadata access were needed. No exemption used. The existing mixed sf positioning discrepancy was confirmed against cc9fc99 with identical IR, selection summary and settled coordinates. Tracked separately under D-04.

## User Setup Required

None.

## Next Phase Readiness

Plan 62-04 must repeat checks for the exact candidate, inspect three PR workflows, obtain human review and report a verdict. REL-03 remains pending.

## Self-Check: PASSED

Verified task commits, affected paths and observed results.
