---
phase: "62"
slug: "architecture-cleanup-and-release-handoff"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-12-24"
---

# Phase 62 - Validation Strategy

## Test Infrastructure

testthat edition 3 (`DESCRIPTION`), devtools, sf, Chromote, pkgdown, gh. No new framework. Run at the repo root. Use installed R and Chromium; on this host prepend `/opt/homebrew/Cellar/r/4.6.2/bin` to PATH for all R/Rscript calls. Set NOT_CRAN, GG2D3_BROWSER_VISUAL_SMOKE and GG2D3_BROWSER_VISUAL_CI to true and CHROMOTE_CHROME to the executable below for strict browser runs. For sandbox port failures request approval to rerun outside the sandbox. Never disable checks to resolve a failure.

## Sampling Rate

- After each task: its C command below and inspect counts, source changes and negative cases specified in the plan. Target fast feedback within 60 seconds; browser jobs, package checks and CI are longer separate gates.
- After each code wave and before verification: full package suite, estimated minutes, recorded per revision. Reuse unchanged results only for the same tested commit. Replay the full release checks on the final candidate.
- Environment exceptions require mapped non-skipped strict CI on the exact same SHA. Do not waive failed assertions or manual checks.

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 62-01-01 | 01 | 1 | ARCH-01 | T-62-01 | Source/geometry order retained | IR baseline | C1 | W0 new fixture | pending |
| 62-01-02 | 01 | 1 | ARCH-01 | T-62-01 | No panel mixing | unit + IR | C2 | existing tooling | pending |
| 62-02-01 | 02 | 2 | ARCH-02 | T-62-02 | No private data in callbacks | DOM + identity | C3 | existing tooling | pending |
| 62-02-02 | 02 | 2 | ARCH-03 | T-62-03 | Known fallback behavior | compatibility | C4 | existing tooling | pending |
| 62-03-01 | 03 | 3 | REL-03 | T-62-04 | Inspect only selected root | CLI | C5 | existing tooling | pending |
| 62-03-02 | 03 | 3 | REL-03 | T-62-05 | No stale or skipped proof | release | C6 | existing tooling | pending |
| 62-04-01 | 04 | 4 | REL-03 | T-62-06 | Match PR and checkouts | CI logs + artifacts | C7 | existing tooling | pending |
| 62-04-02 | 04 | 4 | REL-03 | T-62-07 | Review verified generated site | human + CLI | C8 | existing tooling | pending |
| 62-04-03 | 04 | 4 | REL-03 | T-62-08 | Fail closed, no publishing | ledger audit | C9 | created in 02 | pending |

## Commands

Use fresh output paths. PR is the candidate pull request number; SITE_ROOT is the extracted root containing articles/ from its pkgdown run. C7 exit 8 means pending; poll up to 30 minutes and inspect all jobs and checkout SHAs. C9 needs CANDIDATE exported from the live PR head. Its consistency check alone is not proof of readiness.

```sh
# Preflight before spatial checks
rtk Rscript --vanilla tools/spatial-preflight.R
# C1
rtk env PATH="/opt/homebrew/Cellar/r/4.6.2/bin:$PATH" NOT_CRAN=true GG2D3_BROWSER_VISUAL_SMOKE=true GG2D3_BROWSER_VISUAL_CI=true CHROMOTE_CHROME=/Applications/Chromium.app/Contents/MacOS/Chromium Rscript --vanilla -e 'd <- as.data.frame(devtools::test(filter = "sf-aggregation|sf-ir|sf-annotations-ir", stop_on_failure = TRUE)); stopifnot(nrow(d) > 0, sum(d$passed) > 0, !any(d$failed > 0), !any(d$error), !any(d$skipped))'
# C2
rtk env PATH="/opt/homebrew/Cellar/r/4.6.2/bin:$PATH" NOT_CRAN=true GG2D3_BROWSER_VISUAL_SMOKE=true GG2D3_BROWSER_VISUAL_CI=true CHROMOTE_CHROME=/Applications/Chromium.app/Contents/MacOS/Chromium Rscript --vanilla -e 'd <- as.data.frame(devtools::test(filter = "sf-aggregation|sf-ir|sf-annotations-ir|identity", stop_on_failure = TRUE)); stopifnot(nrow(d) > 0, sum(d$passed) > 0, !any(d$failed > 0), !any(d$error), !any(d$skipped))'
# C3
rtk env PATH="/opt/homebrew/Cellar/r/4.6.2/bin:$PATH" NOT_CRAN=true GG2D3_BROWSER_VISUAL_SMOKE=true GG2D3_BROWSER_VISUAL_CI=true CHROMOTE_CHROME=/Applications/Chromium.app/Contents/MacOS/Chromium Rscript --vanilla -e 'd <- as.data.frame(devtools::test(filter = "sf-browser|sf-annotations-browser|renderer-wiring-contracts|identity|polygon-browser|polygon-interactivity", stop_on_failure = TRUE)); stopifnot(nrow(d) > 0, sum(d$passed) > 0, !any(d$failed > 0), !any(d$error), !any(d$skipped))'
# C4
rtk env PATH="/opt/homebrew/Cellar/r/4.6.2/bin:$PATH" NOT_CRAN=true GG2D3_BROWSER_VISUAL_SMOKE=true GG2D3_BROWSER_VISUAL_CI=true CHROMOTE_CHROME=/Applications/Chromium.app/Contents/MacOS/Chromium Rscript --vanilla -e 'd <- as.data.frame(devtools::test(filter = "ggplot2-compat", stop_on_failure = TRUE)); stopifnot(nrow(d) > 0, sum(d$passed) > 0, !any(d$failed > 0), !any(d$error), !any(d$skipped))'
# C5
rtk Rscript --vanilla tools/inspect-pkgdown-publication.R --site-root docs --require-rendered-sf true --require-rendered-crosstalk true
# C6
rtk Rscript --vanilla -e 'd <- jsonlite::read_json("test_output/test-reduction/release-all.json"); stopifnot(d$cases > 0, d$passed > 0, d$failed == 0, d$error == 0, d$skipped == 0)'
# C7
rtk gh pr checks "$PR"
# C8
rtk Rscript --vanilla tools/inspect-pkgdown-publication.R --site-root "$SITE_ROOT" --require-rendered-sf true --require-rendered-crosstalk true
# C9
rtk Rscript --vanilla -e 'x <- readLines(".planning/phases/62-architecture-cleanup-and-release-handoff/62-RELEASE-READINESS.md"); h <- Sys.getenv("CANDIDATE"); stopifnot(grepl("^[0-9a-f]{40}$", h), paste("Candidate:", h) %in% x, sum(startsWith(x,"Verdict:")) == 1L, "Verdict: READY" %in% x, all(paste(c("Package","Help","BuildCheck","Site","Visual","Matrix","PRSite","PRBrowser","Human"),"PASS") %in% x), !any(startsWith(x,"Blocker:")))'
# Full package suite
rtk env PATH="/opt/homebrew/Cellar/r/4.6.2/bin:$PATH" NOT_CRAN=true GG2D3_BROWSER_VISUAL_SMOKE=true GG2D3_BROWSER_VISUAL_CI=true CHROMOTE_CHROME=/Applications/Chromium.app/Contents/MacOS/Chromium Rscript --vanilla -e 'd <- as.data.frame(devtools::test(stop_on_failure = TRUE)); stopifnot(nrow(d) > 0, sum(d$passed) > 0, !any(d$failed > 0), !any(d$error), !any(d$skipped))'
# Release checks, run after documentation generation and fresh build
rtk env PATH="/opt/homebrew/Cellar/r/4.6.2/bin:$PATH" NOT_CRAN=true GG2D3_BROWSER_VISUAL_SMOKE=true GG2D3_BROWSER_VISUAL_CI=true CHROMOTE_CHROME=/Applications/Chromium.app/Contents/MacOS/Chromium Rscript --vanilla tools/test-release.R all
```

## Wave 0 Requirements

- [ ] 62-01-01 creates `tests/testthat/test-sf-aggregation.R` against current public behavior before any source edit. Confirm it runs, not merely that the filter matches other tests.
- [ ] Confirm R PATH, spatial preflight, Pandoc, Chromium and gh availability. Fix the obsolete inspector path in 62-03-01 before relying on C5/C8.

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|---|---|---|---|
| Generated site | REL-03 | User approval required | Review fresh basic plots, county tooltip name and numeric area, cross-panel selection and reset, and the two solid polygon rings with clear hole, no diagonal. Record explicit approval or mismatch by region. |
| Evidence scope | REL-03 | Equivalence and exceptions need judgment | Match PR head and checkout SHAs, warning causes and non-skipped strict CI replacements. Do not publish. |

## Validation Sign-Off

- [ ] Every automated verification and baseline dependency observed; no three consecutive unverified tasks.
- [ ] No watch-mode test runners; bounded feedback and terminal CI runs recorded.
- [ ] Evidence and exceptions reviewed, manual checks complete.
- [ ] Set validation status and Nyquist compliance only after validation.

**Approval:** pending
