/**
 * gg2d3 Point Geom Renderer
 *
 * Renders geom_point as SVG circles or paths.
 * Handles:
 * - Continuous and categorical scales
 * - Size aesthetic with mm->px conversion
 * - Color/fill aesthetics with ggplot2 fill=NA behavior
 * - Stroke width
 *
 * @module gg2d3.geoms.point
 */

(function() {
  'use strict';

  /**
   * Render point geom as SVG circles.
   *
   * ggplot2 behavior:
   * - If fill is NA, use colour for solid points (no stroke)
   * - If fill is set, use fill for interior and colour for stroke
   * - Size is in mm (diameter), converted to pixel radius
   *
   * @param {Object} layer - Layer object from IR
   * @param {d3.Selection} g - D3 plot group selection
   * @param {Function} xScale - D3 x scale
   * @param {Function} yScale - D3 y scale
   * @param {Object} options - Rendering options
   * @returns {number} Number of points drawn
   */
  function renderPoint(layer, g, xScale, yScale, options) {
    // Get utilities
    const val = window.gg2d3.helpers.val;
    const num = window.gg2d3.helpers.num;
    const asRows = window.gg2d3.helpers.asRows;
    const mmToPxRadius = window.gg2d3.constants.mmToPxRadius;
    const { strokeColor, fillColor, opacity } =
      window.gg2d3.geomRegistry.makeColorAccessors(layer, options);

    const aes = layer.aes || {};
    const params = layer.params || {};
    const dat = asRows(layer.data);

    // Helper to get column value from row
    const get = (d, k) => (k && d != null) ? d[k] : null;

    const isXBand = typeof xScale.bandwidth === "function";
    const isYBand = typeof yScale.bandwidth === "function";
    const flip = !!options.flip;

    // Filter valid points
    const pts = dat.filter(d => {
      const xVal = isXBand ? val(get(d, aes.x)) : num(get(d, aes.x));
      const yVal = isYBand ? val(get(d, aes.y)) : num(get(d, aes.y));
      return xVal != null && yVal != null;
    });

    const defaultSize = params.size || 1.5;

    function getLegendIdentity(datum) {
      const candidates = [
        { aesthetic: 'fill', mapping: aes.fill },
        { aesthetic: 'colour', mapping: aes.color },
        { aesthetic: 'shape', mapping: aes.shape },
        { aesthetic: 'size', mapping: aes.size }
      ];

      for (let i = 0; i < candidates.length; i++) {
        const candidate = candidates[i];
        if (!candidate.mapping) continue;

        const raw = val(get(datum, candidate.mapping));
        if (raw === null || raw === undefined) continue;
        if (typeof raw === 'number' && Number.isFinite(raw)) continue;

        const level = String(raw).trim();
        if (!level) continue;

        return {
          key: candidate.aesthetic + '::' + level,
          level: level,
          aesthetic: candidate.aesthetic
        };
      }

      return null;
    }

    // Helper: get pixel position from scale + value, centering for band scales
    function scalePos(scale, v, isBand) {
      return isBand ? scale(v) + scale.bandwidth() / 2 : scale(v);
    }

    function shapeCode(d) {
      const value = val(get(d, "shape"));
      return value == null || value === "NA" ? (params.shape == null ? 19 : +params.shape) : +value;
    }
    function isCircle(d) { return [16, 19, 20, 21].includes(shapeCode(d)); }
    function xPos(d) {
      return flip ? scalePos(yScale, isYBand ? val(get(d, aes.y)) : num(get(d, aes.y)), isYBand) :
        scalePos(xScale, isXBand ? val(get(d, aes.x)) : num(get(d, aes.x)), isXBand);
    }
    function yPos(d) {
      return flip ? scalePos(xScale, isXBand ? val(get(d, aes.x)) : num(get(d, aes.x)), isXBand) :
        scalePos(yScale, isYBand ? val(get(d, aes.y)) : num(get(d, aes.y)), isYBand);
    }
    function radius(d) {
      const size = val(get(d, "size"));
      return Math.max(0, mmToPxRadius(size == null ? defaultSize : +size));
    }
    function style(d) {
      const fill = val(get(d, "fill"));
      return window.gg2d3.legend.pointStyle(shapeCode(d), strokeColor(d),
        fill == null || fill === "NA" ? null : fillColor(d));
    }

    // Preserve circle nodes for circular shapes; use actual SVG glyph paths for others.
    const sel = g.append("g").selectAll(".geom-point").data(pts);
    sel.enter().append(function(d) {
      return document.createElementNS("http://www.w3.org/2000/svg", isCircle(d) ? "circle" : "path");
    })
      .attr("class", "geom-point")
      .attr("data-shape", shapeCode)
      .attr("cx", d => isCircle(d) ? xPos(d) : null)
      .attr("cy", d => isCircle(d) ? yPos(d) : null)
      .attr("r", d => isCircle(d) ? radius(d) : null)
      .attr("data-cx", d => isCircle(d) ? null : xPos(d))
      .attr("data-cy", d => isCircle(d) ? null : yPos(d))
      .attr("transform", d => isCircle(d) ? null :
        `translate(${xPos(d)},${yPos(d)})${window.gg2d3.legend.symbolRotation(shapeCode(d)) ? ` rotate(${window.gg2d3.legend.symbolRotation(shapeCode(d))})` : ""}`)
      .attr("d", d => isCircle(d) ? null : d3.symbol()
        .type(window.gg2d3.legend.symbolType(shapeCode(d))).size(Math.PI * radius(d) * radius(d))())
      .attr("fill", d => style(d).fill)
      .attr("stroke", d => style(d).stroke)
      .attr("stroke-width", d => {
        const stroke = val(get(d, "stroke"));
        return stroke == null ? 0.5 : stroke;
      })
      .attr("opacity", d => opacity(d))
      .attr("data-legend-key", d => {
        const identity = getLegendIdentity(d);
        return identity ? identity.key : null;
      })
      .attr("data-legend-level", d => {
        const identity = getLegendIdentity(d);
        return identity ? identity.level : null;
      })
      .attr("data-legend-aesthetic", d => {
        const identity = getLegendIdentity(d);
        return identity ? identity.aesthetic : null;
      });

    return pts.length;
  }

  // Register with geom registry
  window.gg2d3.geomRegistry.register('point', renderPoint);

})();
