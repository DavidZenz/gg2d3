/**
 * gg2d3 Geom Registry Module
 *
 * Central registry for geom renderers. Provides:
 * - register() - Add new geom renderer
 * - render() - Dispatch to appropriate renderer
 * - has() - Check if geom registered
 * - list() - List all registered geoms
 * - makeColorAccessors() - Utility for creating color/fill/opacity accessors
 *
 * @module gg2d3.geomRegistry
 */

(function() {
  'use strict';

  // Initialize namespace
  if (!window.gg2d3) window.gg2d3 = {};
  if (!window.gg2d3.geomRegistry) window.gg2d3.geomRegistry = {};

  // Registry storage: geom name -> renderer function
  const renderers = {};

  /**
   * Geom Renderer Interface
   *
   * All geom renderers must implement this function signature:
   *
   * @callback GeomRenderer
   * @param {Object} layer - Layer object from IR
   * @param {Object} layer.data - Layer data (column-oriented or row array)
   * @param {Object} layer.aes - Aesthetic mappings {x, y, color, fill, size, ...}
   * @param {Object} layer.params - Static parameters (colour, fill, size, linewidth, ...)
   * @param {string} layer.geom - Geom type name
   * @param {d3.Selection} g - D3 selection of plot group (with transform applied)
   * @param {Function} xScale - D3 x scale
   * @param {Function} yScale - D3 y scale
   * @param {Object} options - Rendering options
   * @param {Function} options.colorScale - D3 color scale (if defined)
   * @returns {number} Number of marks drawn (for debugging)
   *
   * @example
   * function renderPoint(layer, g, xScale, yScale, options) {
   *   const { strokeColor, fillColor, opacity } =
   *     window.gg2d3.geomRegistry.makeColorAccessors(layer, options);
   *
   *   // ... render circles using accessors ...
   *
   *   return numPointsDrawn;
   * }
   */

  /**
   * Register a geom renderer.
   * Allows multiple names (aliases) for same renderer.
   *
   * @param {string|Array<string>} names - Geom name(s) to register
   * @param {GeomRenderer} renderer - Renderer function
   *
   * @example
   * registerGeom('point', renderPoint);
   * registerGeom(['line', 'path'], renderLine);
   */
  function registerGeom(names, renderer) {
    const nameArray = Array.isArray(names) ? names : [names];
    nameArray.forEach(name => {
      renderers[name] = renderer;
    });
  }

  /**
   * Check if geom is registered.
   *
   * @param {string} name - Geom name
   * @returns {boolean} True if registered
   */
  function hasGeom(name) {
    return !!renderers[name];
  }

  /**
   * List all registered geom names.
   *
   * @returns {Array<string>} Array of geom names
   */
  function listGeoms() {
    return Object.keys(renderers);
  }

  /**
   * Render a layer using the registered renderer.
   * Logs warning if geom not registered.
   *
   * @param {Object} layer - Layer object from IR
   * @param {d3.Selection} g - D3 plot group selection
   * @param {Function} xScale - D3 x scale
   * @param {Function} yScale - D3 y scale
   * @param {Object} options - Rendering options
   * @returns {number} Number of marks drawn (0 if not found)
   */
  function renderGeom(layer, g, xScale, yScale, options) {
    const renderer = renderers[layer.geom];
    if (!renderer) {
      console.warn(`gg2d3: Unknown geom type "${layer.geom}" - no renderer registered`);
      return 0;
    }
    return renderer(layer, g, xScale, yScale, options);
  }

  /**
   * Create color/fill/opacity accessor functions for a layer.
   * Handles aesthetic mappings, color scales, and static parameters.
   *
   * Uses gg2d3.helpers utilities and gg2d3.scales.convertColor.
   *
   * @param {Object} layer - Layer object from IR
   * @param {Object} options - Rendering options
   * @param {Function} options.colorScale - D3 color scale (if defined)
   * @returns {Object} Accessor functions {strokeColor, fillColor, opacity}
   *
   * @example
   * const { strokeColor, fillColor, opacity } = makeColorAccessors(layer, options);
   * circle.attr("fill", d => fillColor(d))
   *       .attr("stroke", d => strokeColor(d))
   *       .attr("opacity", d => opacity(d));
   */
  function makeColorAccessors(layer, options) {
    const aes = layer.aes || {};
    const params = layer.params || {};
    const colorScale = options.colorScale || (() => null);

    // Get helper functions
    const val = window.gg2d3.helpers.val;
    const isValidColor = window.gg2d3.helpers.isValidColor;
    const convertColor = window.gg2d3.scales.convertColor;

    // Helper to get column value from row
    const get = (d, k) => (k && d != null) ? d[k] : null;

    /**
     * Get stroke/border color for a data point.
     * Priority: aes.color (mapped) > params.colour (static) > 'currentColor'
     */
    const strokeColor = d => {
      if (aes.color) {
        const v = val(get(d, aes.color));
        // If it's already a valid color (hex or named like "black"), use it directly
        if (isValidColor(v)) return convertColor(v);
        // Try R color conversion (e.g., "grey50" -> "#7F7F7F")
        const converted = convertColor(v);
        if (converted !== v) return converted;
        // Otherwise map through color scale
        const mapped = colorScale(v);
        return mapped || convertColor(params.colour) || "currentColor";
      }
      return convertColor(params.colour) || "currentColor";
    };

    /**
     * Get fill color for a data point.
     * Priority: aes.fill (mapped) > params.fill (static) > 'grey35'
     */
    const fillColor = d => {
      if (aes.fill) {
        const v = val(get(d, aes.fill));
        // If it's already a valid color (hex or named), use it directly
        if (isValidColor(v)) return convertColor(v);
        // Try R color conversion (e.g., "grey70" -> "#B3B3B3")
        const converted = convertColor(v);
        if (converted !== v) return converted;
        // Otherwise map through color scale
        const mapped = colorScale(v);
        return mapped || convertColor(params.fill) || "grey35";
      }
      return convertColor(params.fill) || "grey35";
    };

    /**
     * Get opacity for a data point.
     * Priority: aes.alpha (mapped) > 1.0 (fully opaque)
     */
    const opacity = d => {
      if (aes.alpha) {
        const v = val(get(d, aes.alpha));
        return (v == null ? 1 : +v);
      }
      return 1;
    };

    return { strokeColor, fillColor, opacity };
  }

  /**
   * Update (reposition) all geom elements using new scales.
   * Centralizes element updates for zoom and transitions.
   *
   * @param {d3.Selection} container - Container holding the panels/groups
   * @param {Function} xScale - D3 x scale
   * @param {Function} yScale - D3 y scale
   * @param {Object} options - Update options (flip, transition)
   */
  function updateGeoms(container, xScale, yScale, options) {
    const flip = !!options.flip;
    const t = options.transition || d3.transition().duration(0);
    const val = window.gg2d3.helpers.val;
    const num = window.gg2d3.helpers.num;

    const xScaleFunc = flip ? yScale : xScale;
    const yScaleFunc = flip ? xScale : yScale;
    const isXBand = typeof xScale.bandwidth === "function";
    const isYBand = typeof yScale.bandwidth === "function";

    function bandValue(d, centerKey, boundKey) {
      const center = val(d && d[centerKey]);
      if (center !== null && center !== undefined) return center;
      return val(d && d[boundKey]);
    }

    function scalePos(scale, v) {
      return typeof scale.bandwidth === "function" ? scale(v) + scale.bandwidth() / 2 : scale(v);
    }

    function textX(d) {
      return flip ? scalePos(yScale, d.y) : scalePos(xScale, d.x);
    }

    function textY(d) {
      return flip ? scalePos(xScale, d.x) : scalePos(yScale, d.y);
    }

    function textRotation(d, x, y) {
      const angle = num(d && d.angle);
      if (!Number.isFinite(angle) || angle === 0) return null;
      return 'rotate(' + angle + ' ' + x + ' ' + y + ')';
    }

    function labelTransform(d) {
      const x = textX(d);
      const y = textY(d);
      const angle = num(d && d.angle);
      const rotate = Number.isFinite(angle) && angle !== 0 ? ' rotate(' + angle + ')' : '';
      return 'translate(' + x + ',' + y + ')' + rotate;
    }

    function bandBounds(d, axis, scale) {
      return window.gg2d3.scales.bandRectBounds(scale, val(d[axis]), val(d[axis+'min']), val(d[axis+'max']));
    }

    function rectX(d) {
      if (isXBand) return Math.min.apply(null, bandBounds(d, 'x', xScale));
      return Math.min(xScale(num(d.xmin)), xScale(num(d.xmax)));
    }

    function rectY(d) {
      if (isYBand) return Math.min.apply(null, bandBounds(d, 'y', yScale));
      return Math.min(yScale(num(d.ymin)), yScale(num(d.ymax)));
    }

    function rectWidth(d) {
      if (isXBand) { const b = bandBounds(d, 'x', xScale); return Math.abs(b[1]-b[0]); }
      return Math.abs(xScale(num(d.xmax)) - xScale(num(d.xmin)));
    }

    function rectHeight(d) {
      if (isYBand) { const b = bandBounds(d, 'y', yScale); return Math.abs(b[1]-b[0]); }
      return Math.abs(yScale(num(d.ymax)) - yScale(num(d.ymin)));
    }

    function flippedRectX(d) {
      if (isYBand) return Math.min.apply(null, bandBounds(d, 'y', yScale));
      return Math.min(yScale(num(d.ymin)), yScale(num(d.ymax)));
    }

    function flippedRectY(d) {
      if (isXBand) return Math.min.apply(null, bandBounds(d, 'x', xScale));
      return Math.min(xScale(num(d.xmin)), xScale(num(d.xmax)));
    }

    function flippedRectWidth(d) {
      if (isYBand) { const b = bandBounds(d, 'y', yScale); return Math.abs(b[1]-b[0]); }
      return Math.abs(yScale(num(d.ymax)) - yScale(num(d.ymin)));
    }

    function flippedRectHeight(d) {
      if (isXBand) { const b = bandBounds(d, 'x', xScale); return Math.abs(b[1]-b[0]); }
      return Math.abs(xScale(num(d.xmax)) - xScale(num(d.xmin)));
    }

    // geom_point
    container.selectAll('circle.geom-point')
      .transition(t)
      .attr('cx', d => scalePos(xScaleFunc, flip ? d.y : d.x))
      .attr('cy', d => scalePos(yScaleFunc, flip ? d.x : d.y));

    container.selectAll('path.geom-point')
      .transition(t)
      .attr('data-cx', d => scalePos(xScaleFunc, flip ? d.y : d.x))
      .attr('data-cy', d => scalePos(yScaleFunc, flip ? d.x : d.y))
      .attr('transform', function(d) {
        const x = scalePos(xScaleFunc, flip ? d.y : d.x), y = scalePos(yScaleFunc, flip ? d.x : d.y);
        return `translate(${x},${y})${window.gg2d3.legend.symbolRotation(d.shape) ? ` rotate(${window.gg2d3.legend.symbolRotation(d.shape)})` : ''}`;
      });

    // Bar x bounds come from ggplot's built xmin/xmax, including dodging.
    container.selectAll('rect.geom-bar').transition(t).each(function(d) {
      const b = isXBand ? window.gg2d3.scales.bandRectBounds(xScale, null, num(d.xmin), num(d.xmax)) :
        [xScale(num(d.xmin)), xScale(num(d.xmax))];
      const y0 = yScale(num(d.ymin)), y1 = yScale(num(d.ymax));
      const categoryStart = Math.min(b[0], b[1]), categorySize = Math.abs(b[1] - b[0]);
      const valueStart = Math.min(y0, y1), valueSize = Math.abs(y1 - y0);
      d3.select(this).attr('x', flip ? valueStart : categoryStart)
        .attr('y', flip ? categoryStart : valueStart)
        .attr('width', flip ? valueSize : categorySize)
        .attr('height', flip ? categorySize : valueSize);
    });

    // geom_rect / geom_tile
    container.selectAll('rect.geom-rect')
      .transition(t)
      .attr('x', d => {
        if (flip) return flippedRectX(d);
        return rectX(d);
      })
      .attr('y', d => {
        if (flip) return flippedRectY(d);
        return rectY(d);
      })
      .attr('width', d => {
        if (flip) return flippedRectWidth(d);
        return rectWidth(d);
      })
      .attr('height', d => {
        if (flip) return flippedRectHeight(d);
        return rectHeight(d);
      });

    // geom_text
    container.selectAll('text.geom-text')
      .transition(t)
      .attr('x', textX)
      .attr('y', textY)
      .attr('transform', d => textRotation(d, textX(d), textY(d)));

    // geom_label
    container.selectAll('g.geom-label')
      .transition(t)
      .attr('transform', labelTransform)
      .attr('data-cx', textX)
      .attr('data-cy', textY);

    // geom_segment
    container.selectAll('line.geom-segment')
      .transition(t)
      .attr('x1', d => xScaleFunc(d.x))
      .attr('y1', d => yScaleFunc(d.y))
      .attr('x2', d => xScaleFunc(d.xend))
      .attr('y2', d => yScaleFunc(d.yend));

    // geom_ribbon, geom_violin, and geom_smooth_ribbon
    const areaRibbon = d3.area()
      .x(pt => xScaleFunc(pt.x))
      .y0(pt => yScaleFunc(pt.ymin))
      .y1(pt => yScaleFunc(pt.ymax));

    container.selectAll('path.geom-ribbon, path.geom-violin, path.geom-smooth-ribbon')
      .transition(t)
      .attr('d', d => areaRibbon(d));

    // Path geoms (line, path, smooth, density-outline)
    const line = d3.line()
      .x(pt => xScaleFunc(pt.x))
      .y(pt => yScaleFunc(pt.y));

    container.selectAll('path.geom-line, path.geom-path, path.geom-smooth, path.geom-density-outline')
      .transition(t)
      .attr('d', d => line(d));

    // Closed path geoms (polygon)
    const closedLine = d3.line()
      .curve(d3.curveLinearClosed)
      .x(pt => scalePos(xScaleFunc, flip ? pt.y : pt.x))
      .y(pt => scalePos(yScaleFunc, flip ? pt.x : pt.y));

    container.selectAll('path.geom-polygon')
      .transition(t)
      .attr('d', d => {
        const points = (d && d._polygonPoints) || [];
        return Array.isArray(points[0])
          ? points.map(ring => closedLine(ring)).join('')
          : closedLine(points);
      });

    // geom_area & geom_density
    // ggplot2 density uses ymin for stacking, else it fills to baseline (usually 0)
    // We'll use a helper that checks for ymin
    container.selectAll('path.geom-area, path.geom-density')
      .transition(t)
      .attr('d', function(d) {
        const hasYmin = d.some(p => p.ymin != null);
        const y0Func = hasYmin ? (p => yScaleFunc(p.ymin)) : (p => yScaleFunc(p.y0 !== undefined ? p.y0 : 0));
        const areaGen = d3.area()
          .x(p => xScaleFunc(p.x))
          .y0(y0Func)
          .y1(p => yScaleFunc(p.y));
        return areaGen(d);
      });

    // geom_boxplot
    container.selectAll('rect.geom-boxplot-box')
      .transition(t)
      .attr('x', d => Math.min(xScaleFunc(d.xmin), xScaleFunc(d.xmax)))
      .attr('y', d => Math.min(yScaleFunc(d.ymin), yScaleFunc(d.ymax)))
      .attr('width', d => Math.abs(xScaleFunc(d.xmax) - xScaleFunc(d.xmin)))
      .attr('height', d => Math.abs(yScaleFunc(d.ymax) - yScaleFunc(d.ymin)));

    container.selectAll('line.geom-boxplot-whisker, line.geom-boxplot-median, line.geom-boxplot-staple')
      .transition(t)
      .attr('x1', d => xScaleFunc(d.x))
      .attr('y1', d => yScaleFunc(d.y))
      .attr('x2', d => xScaleFunc(d.xend))
      .attr('y2', d => yScaleFunc(d.yend));

    container.selectAll('circle.geom-boxplot-outlier')
      .transition(t)
      .attr('cx', d => xScaleFunc(d.x))
      .attr('cy', d => yScaleFunc(d.y));

    // Reference intercepts are logical coordinates; flip swaps physical axes.
    const hlines = container.selectAll('line.geom-hline').transition(t);
    hlines.attr(flip ? 'x1' : 'y1', d => yScale(d.yintercept))
      .attr(flip ? 'x2' : 'y2', d => yScale(d.yintercept));
    const vlines = container.selectAll('line.geom-vline').transition(t);
    vlines.attr(flip ? 'y1' : 'x1', d => xScale(d.xintercept))
      .attr(flip ? 'y2' : 'x2', d => xScale(d.xintercept));
    container.selectAll('line.geom-abline').transition(t)
      .attr('x1', function() { const p = this.__gg2d3_abline_points; return p ? (flip ? yScale(p[0].y) : xScale(p[0].x)) : null; })
      .attr('y1', function() { const p = this.__gg2d3_abline_points; return p ? (flip ? xScale(p[0].x) : yScale(p[0].y)) : null; })
      .attr('x2', function() { const p = this.__gg2d3_abline_points; return p ? (flip ? yScale(p[1].y) : xScale(p[1].x)) : null; })
      .attr('y2', function() { const p = this.__gg2d3_abline_points; return p ? (flip ? xScale(p[1].x) : yScale(p[1].y)) : null; });

    // geom_dotplot
    container.selectAll('circle.geom-dotplot')
      .transition(t)
      .attr('cx', d => xScaleFunc(d.x))
      .attr('cy', d => yScaleFunc(d.y));

    // geom_rug
    container.selectAll('line.geom-rug')
      .transition(t)
      .each(function(d) {
        // Rugs are complex because of multiple sides, but we can update positions
        // if we identify which side they belong to. For now, let's just update
        // the coordinate that maps to data.
        const line = d3.select(this);
        const parent = d3.select(this.parentNode);
        const side = parent.attr('class').split('-').pop();
        if (side === 'b' || side === 't') {
          line.attr('x1', xScaleFunc(d.x)).attr('x2', xScaleFunc(d.x));
        } else {
          line.attr('y1', yScaleFunc(d.y)).attr('y2', yScaleFunc(d.y));
        }
      });

    // geom_interval: errorbar
    container.selectAll('g.geom-interval-errorbar g.interval-item')
      .each(function(d) {
        var g = d3.select(this);
        g.select('line.interval-line').transition(t)
          .attr('x1', flip ? yScaleFunc(d.ymin) : xScaleFunc(d.x))
          .attr('x2', flip ? yScaleFunc(d.ymax) : xScaleFunc(d.x))
          .attr('y1', flip ? xScaleFunc(d.x) : yScaleFunc(d.ymin))
          .attr('y2', flip ? xScaleFunc(d.x) : yScaleFunc(d.ymax));
        g.select('line.errorbar-cap-top').transition(t)
          .attr('x1', flip ? yScaleFunc(d.ymax) : xScaleFunc(d.xmin))
          .attr('x2', flip ? yScaleFunc(d.ymax) : xScaleFunc(d.xmax))
          .attr('y1', flip ? xScaleFunc(d.xmin) : yScaleFunc(d.ymax))
          .attr('y2', flip ? xScaleFunc(d.xmax) : yScaleFunc(d.ymax));
        g.select('line.errorbar-cap-bottom').transition(t)
          .attr('x1', flip ? yScaleFunc(d.ymin) : xScaleFunc(d.xmin))
          .attr('x2', flip ? yScaleFunc(d.ymin) : xScaleFunc(d.xmax))
          .attr('y1', flip ? xScaleFunc(d.xmin) : yScaleFunc(d.ymin))
          .attr('y2', flip ? xScaleFunc(d.xmax) : yScaleFunc(d.ymin));
      });

    // geom_interval: linerange
    container.selectAll('g.geom-interval-linerange g.interval-item')
      .each(function(d) {
        var g = d3.select(this);
        g.select('line.interval-line').transition(t)
          .attr('x1', flip ? yScaleFunc(d.ymin) : xScaleFunc(d.x))
          .attr('x2', flip ? yScaleFunc(d.ymax) : xScaleFunc(d.x))
          .attr('y1', flip ? xScaleFunc(d.x) : yScaleFunc(d.ymin))
          .attr('y2', flip ? xScaleFunc(d.x) : yScaleFunc(d.ymax));
      });

    // geom_interval: pointrange
    container.selectAll('g.geom-interval-pointrange g.interval-item')
      .each(function(d) {
        var g = d3.select(this);
        g.select('line.interval-line').transition(t)
          .attr('x1', flip ? yScaleFunc(d.ymin) : xScaleFunc(d.x))
          .attr('x2', flip ? yScaleFunc(d.ymax) : xScaleFunc(d.x))
          .attr('y1', flip ? xScaleFunc(d.x) : yScaleFunc(d.ymin))
          .attr('y2', flip ? xScaleFunc(d.x) : yScaleFunc(d.ymax));
        g.select('circle.pointrange-point').transition(t)
          .attr('cx', flip ? yScaleFunc(d.y) : xScaleFunc(d.x))
          .attr('cy', flip ? xScaleFunc(d.x) : yScaleFunc(d.y));
      });
  }

  // Export to window.gg2d3.geomRegistry namespace
  window.gg2d3.geomRegistry.register = registerGeom;
  window.gg2d3.geomRegistry.render = renderGeom;
  window.gg2d3.geomRegistry.has = hasGeom;
  window.gg2d3.geomRegistry.list = listGeoms;
  window.gg2d3.geomRegistry.makeColorAccessors = makeColorAccessors;
  window.gg2d3.geomRegistry.updateGeoms = updateGeoms;

})();
