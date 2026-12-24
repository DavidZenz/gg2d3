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

## Residual risks and follow-up

- **Pre-existing cross-layer brush collision (D-04).** Reproduced on the original cc9fc995ec94f69741ffbad62c5e3eeec76cdec9 export and after collection extraction. With two point rows (A, B) plus two independent label rows in the same facets, both built layers can number rows 1 and 2. A full-panel brush keeps only the first matching ID even though the label click is correct. `dedupeSelectedDataByRowId` in `inst/htmlwidgets/modules/brush.js` uses row_id without layer identity. Track a separate decision on shared versus independent sources and preserve same-feature multipoint deduplication. No brush behavior change in this phase.
- The installed sf library reports build-time GEOS 3.14.1 versus runtime 3.15.1 on attachment. Check spatial results and retain backend causes. This host diagnostic is separate from the longitude/latitude anchor warnings.
- Polygon support is limited to supplied rings, not topology repair. Confirm the open hole, no diagonal and both solid outlines on the candidate artifact.
