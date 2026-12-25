# gg2d3 v1.15 release-readiness ledger

Internal maintenance record. v1.15 is the milestone; the development package version is unchanged.

Candidate: pending
Verdict: BLOCKED

Blocker: Candidate validation and explicit review of its generated site are pending.

```text
Package BLOCKED
Help BLOCKED
BuildCheck BLOCKED
Site BLOCKED
Visual BLOCKED
Matrix BLOCKED
PRSite BLOCKED
PRBrowser BLOCKED
Human BLOCKED
```

A green job alone is insufficient. Verify exact revisions, tested content, relevant non-skipped cases, artifacts and warning causes. Only a documented environment block with equivalent strict proof on the same tested commit can replace a local check. Human review cannot be replaced. No merge or publication is authorized by this verdict.

## Compatibility audit

Local R 4.6.2, ggplot2 4.0.3. Reproduce the inventory with
`rtk rg -n 'ggplot2:::|gg2d3_(plot_theme|calc_element|panel_axis|continuous_range|panel_labels)|panel_params' R`.
The five helpers in `R/ggplot2_compat.R` remain unchanged. The only direct private ggplot2 call in R is `plot_theme`. Checked namespace exports locally: `calc_element` is exported, `plot_theme` is not.

| Helper | Consumers and reason | Known dependency and fallback |
|---|---|---|
| gg2d3_plot_theme | R/as_d3_ir.R resolves the effective theme before building theme IR. | No exported equivalent for this plot-level resolution. An error in ggplot2:::plot_theme yields NULL; individual defaults can mask theme drift. |
| gg2d3_calc_element | R/ir_theme_helpers.R, R/ir_facet_helpers.R and R/as_d3_ir.R resolve inherited theme elements, panel spacing and legend position. | Exported ggplot2::calc_element. Missing theme, NULL result or error returns caller default, e.g. right for legend.position. |
| gg2d3_panel_axis | R/as_d3_ir.R and R/ir_facet_helpers.R select x/y, including the flipped case. | Built panel structure, not an exported contract. NULL panel, NULL axis or non-scalar axis returns NULL; otherwise indexes by name. |
| gg2d3_continuous_range | R/ir_scale_helpers.R and R/ir_facet_helpers.R read expanded built positions. | Uses continuous_range then range then NULL; scale helper can warn and fall back to limits. Check if expansion changes. |
| gg2d3_panel_labels | R/as_d3_ir.R display ticks and R/ir_scale_helpers.R temporal metadata. | Calls the built axis get_labels method, drops NA and converts to character. Failure or no labels yields character(0). |

Outside the wrappers, layer data still assumes ggplot_build layout, PANEL/SCALE_X/SCALE_Y alignment, geom/stat classes and original source order. The facet loop indexes panel_params directly; secondary axes use x.sec/y.sec. Axis breaks also read breaks, minor_breaks and get_labels directly. These are existing version sensitivities, not introduced by the collector. No reproducible new compatibility regression; no speculative tests or matrix changes. Check Linux R 4.1 + ggplot2 3.5.0 and release R on Linux/macOS/Windows separately in the PR.

## Development evidence (not final candidate proof)

- Spatial preflight passed. Before/after R filters C1/C2 from 62-VALIDATION.md: 173/211 assertions; all 14 common cases matched. Full first wave: 1,084 passes and 21 existing warnings. The initial local Chromium port failure was resolved by running with port permission; no exemption.
- C3 strict browser/identity/renderer filter: 100 passes, 4 known annotation warnings, zero failed, errored or skipped. The new mixed fixture contributes 21 assertions. Recorded panel point/label counts 1/1, 1/1, 0/0. Brush returned the correct distinct-ID source pair in each populated panel. Click, hover, tooltip, Shiny and brush checked for private fields.
- C4 existing ggplot2-compat tests: 4 passes, no warnings, failures, errors or skips. Exercises missing elements and expanded range. No claim that every private structure is covered.
- Full second wave: 1,105 passes across 42 files, no failures, errors or skips. Same 21 warning causes as Phase 61.
- Local test records: `test_output/phase62/{before,after,wave1,contracts,compat,wave2}.rds`; mixed DOM summary and screenshot under `test_output/browser-visual-smoke/spatial-mixed-panels*`.

## Local gate recipe

All checks use a new `git archive` of the recorded revision. Move the tracked partial `docs/` snapshot outside the export before any generation. Use a private `R_LIBS_USER` with that source installed, verify `find.package("gg2d3")` points there, and run in the export. Use the R PATH and the four strict environment settings in [62-VALIDATION.md](62-VALIDATION.md) for all tests. Raw output is under ignored `test_output/phase62/<revision>/`, never a package or website input.

```sh
rtk Rscript --vanilla tools/spatial-preflight.R
rtk R CMD INSTALL --library="$R_LIBS_USER" .
rtk Rscript --vanilla -e 'd <- as.data.frame(devtools::test(reporter="summary", stop_on_failure=FALSE)); stopifnot(nrow(d)>0, sum(d$passed)>0, !any(d$failed>0 | d$error | d$skipped))'
rtk Rscript --vanilla -e 'pkgload::load_all(quiet=TRUE); source("tools/validate-pkgdown-site.R")' --mode release
rtk Rscript --vanilla tools/inspect-pkgdown-publication.R --site-root docs --require-rendered-sf true --require-rendered-crosstalk true
rtk Rscript --vanilla tools/test-release.R all
rtk R CMD build .
# From an empty sibling check directory:
rtk R CMD check --no-manual ../src/gg2d3_0.0.0.9000.tar.gz
```

Compare help, NAMESPACE, DESCRIPTION, README and NEWS with the archive; inspect built article JSON, JS assets, links, DOM, console and image. Read both release-all.json and its testthat RDS (C6 plus per-case inspection). Compare all warning causes, not just totals. Inspect tar members, testthat.Rout and 00check.log, including the final status. Browser ports and dependency metadata access were allowed for the runs that need them. No dependency upgrades.

Environment: macOS 26.6.2 arm64, R 4.6.2, ggplot2 4.0.3, sf 1.1.2, geojsonsf 2.0.5, Crosstalk 1.2.2, pkgdown 2.2.0, roxygen2 8.0.0, rmarkdown 2.31, Pandoc 3.15, devtools 2.5.2, testthat 3.3.2, Chromote 0.5.1 and Chromium 159.0.8154.112.

### Warning and NOTE policy

- Package tests: one `coord_polar` panel-range fallback and 20 geographic `st_point_on_surface` warnings (4 browser and 16 IR annotation checks), matching Phase 61. The separate release suite exercises three more geographic annotation calls with that same warning; checked against the prior release RDS. These are test messages, not package-check WARNINGs.
- R CMD check: the existing NOTE for `ggplot2:::plot_theme` is accepted for the compatibility reason above. Installed size from both rendered vignettes is INFO. No package-check warnings accepted.
- The separate site log already contained two `gg2d3.zoom: Panel background rect not found` console warnings before this phase. Zoom needs a panel rectangle; investigate background-free examples separately. No JS exceptions accepted. Pandoc reports deprecated math flags from the rendering toolchain; devtools lists available updates. Neither is a new test warning or an R CMD check warning.

## Local rehearsal (provisional)

2026-12-24 UTC, source `9ea57dd5499265f72cd429e86f602b2d25d9eb98`. Evidence: [ignored local bundle](../../../test_output/phase62/9ea57dd5499265f72cd429e86f602b2d25d9eb98/). Not a substitute for the frozen PR candidate.

- **Package and help.** Spatial preflight serialized a valid WGS84 polygon. [Full test results](../../../test_output/phase62/9ea57dd5499265f72cd429e86f602b2d25d9eb98/local62-full.rds): 42 files, 131 cases, 1,105 assertions passed, 21 known warnings, no errors, failures or skips. Regeneration left man/, NAMESPACE, README, NEWS and DESCRIPTION byte-identical.
- **Site.** C5 strict sf and both linked sections rendered. Public article includes two ordinary polygon widgets, the second with two five-vertex subgroups in one group and evenodd fill; news and reference agree. Five generated JS assets matched package source. No missing relative links or public diagnostics article. The standalone `tools/test-release.R site` run on an isolated generated site with the corrected tools and homepage passed 86 assertions in 12 cases (no warnings or skips; [summary](../../../test_output/phase62/release-site.json)). Before fixing the resolver, an artifact containing only the HTML passed by borrowing other files. The regression now fails that partial artifact on the absent `docs/articles/gg2d3.md` and passes a complete site.
- **Release suite.** [JSON](../../../test_output/phase62/9ea57dd5499265f72cd429e86f602b2d25d9eb98/test-reduction/release-all.json) and RDS agree: 17 cases, 276 passes (98 smoke, 86 site, 28 article, 64 sf), 3 existing warnings, no skips, errors or failures. Nine release fixtures passed. Browser bundle: 43 PNG/summary pairs and 28 logs. The polygon has two closed rings, no connecting stroke at either zoom and a clear center.
- **Visual.** [DOM](../../../test_output/phase62/9ea57dd5499265f72cd429e86f602b2d25d9eb98/pkgdown-visual/pkgdown-main-article-dom-summary.json) and [PNG](../../../test_output/phase62/9ea57dd5499265f72cd429e86f602b2d25d9eb98/pkgdown-visual/pkgdown-main-article.png): 50 widgets, 50 SVGs, zero blank, 2/1/2 basic/map/linked plots with 32/32/100/150/150 marks. Console matched baseline. The first rehearsal at bef29db exposed a Chromium capture wrap (4,000 of 4,000 sampled scanlines repeated at 16,384 px). The scaled 636 x 16,000 screenshot covers the entire 1,456 x 36,614 document including linked plots and footer. Only the corrected build is retained as evidence. The runbook pointer now goes to the repository source, avoiding a generated 404.
- **Build and check.** Source SHA-256 `eace5904663e3fa1dca4985393642c8eb5562c3e5268bf1296ad8c381b18b20e`. Both vignettes are included; no planning, diagnostics, raw artifacts or generated website. [00check.log](../../../test_output/phase62/9ea57dd5499265f72cd429e86f602b2d25d9eb98/00check.log): exit 0, zero errors and warnings, one explained NOTE. No environment exceptions. Candidate rerun, PR and human review remain mandatory.

## Residual risks and follow-up

- **Pre-existing cross-layer brush collision (D-04).** Reproduced on the original cc9fc995ec94f69741ffbad62c5e3eeec76cdec9 export and after collection extraction. With two point rows (A, B) plus two independent label rows in the same facets, both built layers can number rows 1 and 2. A full-panel brush keeps only the first matching ID even though the label click is correct. `dedupeSelectedDataByRowId` in `inst/htmlwidgets/modules/brush.js` uses row_id without layer identity. Track a separate decision on shared versus independent sources and preserve same-feature multipoint deduplication. No brush behavior change in this phase.
- **Pre-existing mixed sf positioning (D-04).** Rendering the same three-facet fixture against cc9fc99 and 9ea57dd in one 1000 x 700 Chromium session gave equal serialized IR, identical four settled data-cx/data-cy pairs and identical selection summaries. In facet A the point at (0,0) appears above the label at (3,1), at y=241.14 vs 382.17; geographic tick text is also crowded. Point geometry fits the facet bbox while `scaledAnnotationAnchor` prefers panel scales. Follow up separately on a shared position mapping and readable geographic ticks; do not infer accurate spatial alignment from the interaction tests.
- The installed sf library reports build-time GEOS 3.14.1 versus runtime 3.15.1 on attachment. Check spatial results and retain backend causes. This host diagnostic is separate from the longitude/latitude anchor warnings.
- Polygon support is limited to supplied rings, not topology repair. Confirm the open hole, no diagonal and both solid outlines on the candidate artifact.
