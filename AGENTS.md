# AGENTS.md

This file provides guidance to Codex (Codex.ai/code) when working with
code in this repository.

## Project Overview

**gg2d3** is an R package that renders ggplot2 graphics with D3.js in
the browser via htmlwidgets. It converts ggplot objects into an
intermediate representation (IR) and renders them as D3 SVG
visualizations.

## Development Commands

``` r

# Load package for development
devtools::load_all()

# Update roxygen2 documentation
devtools::document()

# Run tests
devtools::test()

# Run a single test file
testthat::test_file("tests/testthat/test-ir.R")

# Rebuild README (from README.Rmd)
devtools::build_readme()
```

D3 v7 must be vendored locally:

``` r

dir.create("inst/htmlwidgets/lib/d3", recursive = TRUE, showWarnings = FALSE)
download.file("https://d3js.org/d3.v7.min.js",
              destfile = "inst/htmlwidgets/lib/d3/d3.v7.min.js", mode = "wb")
```

## Architecture

The package has a three-layer pipeline:

1.  **R Layer** (`R/as_d3_ir.R`) - Extracts ggplot2 objects and converts
    them to IR
2.  **IR Layer** - JSON-serializable intermediate representation passed
    to JavaScript
3.  **D3 Layer** (`inst/htmlwidgets/gg2d3.js`) - Renders IR as D3 SVG

### Key Files

| File | Purpose |
|----|----|
| `R/gg2d3.R` | Main widget entry point ([`gg2d3()`](https://davidzenz.github.io/gg2d3/reference/gg2d3.md) function) |
| `R/as_d3_ir.R` | ggplot2 → IR converter (~450 lines) |
| `inst/htmlwidgets/gg2d3.js` | D3 rendering engine (~1000 lines) |
| `inst/htmlwidgets/gg2d3.yaml` | htmlwidgets configuration |

### IR Structure

The intermediate representation contains: - `scales` - x/y scale
descriptions (type, domain, range) - `layers` - Array of geom layers
with data and params - `theme` - Extracted theme elements (backgrounds,
grids, axes, text) - `coord` - Coordinate system info (including flip
status)

## Current Feature Support

Core Cartesian points, lines/paths, bars, rects/tiles, text/labels,
polygons, areas/ribbons, intervals, statistical geoms and reference
geoms are registered under `inst/htmlwidgets/modules/geoms/`. Facets,
interactive legends, temporal scales, coordinate flip/fixed/polar, and
sf polygon/point/line families and projected annotations have focused
coverage. See README/vignettes for limits.

## IR And Lifecycle Contract

- New IR declares `ir_version = 1` and `position_space = "built"` on
  positional scales. Numeric data and ranges are already transformed;
  map them linearly. Date/POSIXct use epoch milliseconds. Retain inverse
  metadata for labels/bounds.
- Panels carry their own scale descriptors, breaks and labels. Resolve
  rows via PANEL/SCALE_X/SCALE_Y; never map all categories through the
  first panel.
- Unversioned direct IR retains legacy interpretation. Validate both
  input paths and keep normalization separate from
  [`validate_ir()`](https://davidzenz.github.io/gg2d3/reference/validate_ir.md)’s
  unchanged return value.
- Changed payloads redraw fully. The widget binding owns interaction
  attachment; R helpers only configure `widget$x$interactivity`.
  Redraw/resize reset local zoom/brush and retain compatible legend
  filters and external linked selection.
- Default tooltip content must be escaped. Explicit formatter HTML is
  trusted.

## Validation And Known Limitations

Run `Rscript tools/spatial-preflight.R` before spatial release checks.
Backend errors must retain their cause rather than classifying every
geometry invalid. Use `GG2D3_BROWSER_VISUAL_SMOKE=true` and
`GG2D3_BROWSER_VISUAL_CI=true` with `NOT_CRAN=true` for strict browser
checks. Artifacts belong under `test_output/`. The CI floor is R 4.1 /
ggplot2 3.5.0; release R is checked on three OSes.

`geom_path()` preserves row order; legends and facets are supported.
Remaining limits include compound polygon holes/topology repair,
repelled/rich text, projection-aware sf zoom, arbitrary custom inverse
transforms, and animated incremental data joins. Preserve Phase 61’s
separate polygon-hole scope.
