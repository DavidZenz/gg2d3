# Build a D3-ready IR (intermediate representation) from a ggplot

Numeric positions and domains in version 1 IR are ggplot2-built
coordinates: they have already undergone scale transformations. Temporal
coordinates use epoch milliseconds. Transform metadata is retained for
labels and inverse interactions. Facet panels carry their own scale
descriptors.

## Usage

``` r
as_d3_ir(
  p,
  width = 640,
  height = 400,
  padding = list(top = 20, right = 20, bottom = 40, left = 50)
)
```

## Arguments

- p:

  A ggplot object.

- width:

  Widget width in pixels.

- height:

  Widget height in pixels.

- padding:

  Named list of top, right, bottom, and left plot padding in pixels.

## Value

A version 1 IR list, suitable for gg2d3().
