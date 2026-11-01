# Configure D3 transitions for the widget

Controls zoom-reset transitions. Changed data use a complete redraw
rather than animated enter/update/exit joins. A duration of zero or a
browser reduced motion preference disables animation.

## Usage

``` r
d3_transitions(widget, duration = 500, easing = "cubic-in-out")
```

## Arguments

- widget:

  A gg2d3 widget.

- duration:

  Transition duration in milliseconds (default: 500). Set to 0 to
  disable.

- easing:

  Easing function name (default: "cubic-in-out").

## Value

The modified widget.
