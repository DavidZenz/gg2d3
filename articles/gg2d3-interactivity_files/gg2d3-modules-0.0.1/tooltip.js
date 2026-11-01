/**
 * gg2d3 Tooltip Module
 *
 * Provides singleton tooltip div with viewport-aware positioning and
 * configurable content formatting for interactive D3 visualizations.
 *
 * @module gg2d3.tooltip
 */

(function() {
  'use strict';

  // Initialize gg2d3 namespace if not exists
  if (typeof window.gg2d3 === 'undefined') {
    window.gg2d3 = {};
  }

  const formatterCache = new WeakMap();

  function escapeHtml(value) {
    return String(value == null ? '' : value).replace(/[&<>"']/g, function(ch) {
      return {'&':'&amp;', '<':'&lt;', '>':'&gt;', '"':'&quot;', "'":'&#39;'}[ch];
    });
  }

  function getFormatter(config) {
    if (!config.formatter) return null;
    const src = String(config.formatter).trim();
    const cached = formatterCache.get(config);
    if (cached && cached.source === src) return cached.fn;
    let fn = null;
    try {
      const expression = /^(?:async\s+)?function\b|^(?:\([^)]*\)|[A-Za-z_$][\w$]*)\s*=>/.test(src);
      fn = expression ? (new Function('return (' + src + ');'))() : new Function('d', src);
      if (typeof fn !== 'function') throw new Error('formatter did not evaluate to a function');
    } catch (e) {
      console.warn('gg2d3: Invalid tooltip formatter function:', e);
    }
    formatterCache.set(config, {source:src, fn:fn});
    return fn;
  }

  /**
   * Get or create singleton tooltip div.
   * Creates a single shared tooltip element in document.body on first call.
   *
   * @returns {d3.selection} D3 selection of tooltip div
   */
  function getOrCreate() {
    let tooltip = d3.select('body').select('.gg2d3-tooltip');

    if (tooltip.empty()) {
      tooltip = d3.select('body').append('div')
        .attr('class', 'gg2d3-tooltip')
        .style('position', 'absolute')
        .style('display', 'none')
        .style('pointer-events', 'none')  // Critical: prevents tooltip from intercepting mouse events
        .style('background', 'white')
        .style('border', '1px solid #ccc')
        .style('border-radius', '4px')
        .style('padding', '6px 10px')
        .style('font-family', 'sans-serif')
        .style('font-size', '12px')
        .style('color', '#333')
        .style('box-shadow', '0 2px 4px rgba(0,0,0,0.15)')
        .style('z-index', '9999')
        .style('max-width', '300px')
        .style('line-height', '1.4');
    }

    return tooltip;
  }

  /**
   * Check if a data field maps to a temporal scale.
   *
   * @param {string} field - Data field name (e.g., 'x', 'y', 'xmin')
   * @param {Object} ir - IR object with scales
   * @returns {Object|false} Scale descriptor if temporal, false otherwise
   */
  function getTemporalScale(field, ir) {
    if (!ir || !ir.scales) return false;
    var isTemp = window.gg2d3.scales && window.gg2d3.scales.isTemporalTransform;
    if (!isTemp) return false;

    if ((field === 'x' || field === 'xmin' || field === 'xmax') &&
        ir.scales.x && isTemp(ir.scales.x.transform)) {
      return ir.scales.x;
    }
    if ((field === 'y' || field === 'ymin' || field === 'ymax') &&
        ir.scales.y && isTemp(ir.scales.y.transform)) {
      return ir.scales.y;
    }
    return false;
  }

  /**
   * Format a temporal (millisecond timestamp) value for tooltip display.
   *
   * @param {number} value - Milliseconds since epoch
   * @param {Object} scaleInfo - IR scale descriptor with format/timezone/transform
   * @returns {string} Formatted date/time string
   */
  function formatTemporalValue(value, scaleInfo) {
    var date = new Date(value);
    if (isNaN(date.getTime())) return String(value);

    // Use timezone-aware Intl formatting if timezone provided
    if (scaleInfo.timezone && scaleInfo.timezone !== 'UTC') {
      try {
        var opts = {
          timeZone: scaleInfo.timezone,
          year: 'numeric', month: 'short', day: 'numeric'
        };
        if (scaleInfo.transform === 'time') {
          opts.hour = '2-digit';
          opts.minute = '2-digit';
        }
        return new Intl.DateTimeFormat('en-US', opts).format(date);
      } catch (e) { /* fall through to D3 format */ }
    }

    // Use D3 UTC format with pattern from R, or default
    var translateFormat = window.gg2d3.scales && window.gg2d3.scales.translateFormat;
    var fmt = translateFormat ? translateFormat(scaleInfo.format) : null;
    if (fmt) {
      return d3.utcFormat(fmt)(date);
    }

    // Sensible default: date-only for "date", datetime for "time"
    return scaleInfo.transform === 'time'
      ? d3.utcFormat('%Y-%m-%d %H:%M')(date)
      : d3.utcFormat('%Y-%m-%d')(date);
  }

  /**
   * Remove renderer-private fields from user-facing tooltip data.
   *
   * @param {Object} d - Data row bound to SVG element
   * @returns {Object} Cloned row without underscore-prefixed fields
   */
  function sanitizeTooltipDatum(d) {
    if (window.gg2d3.publicData &&
        typeof window.gg2d3.publicData.sanitizeDatum === 'function') {
      return window.gg2d3.publicData.sanitizeDatum(d) || {};
    }
    if (!d || typeof d !== 'object' || Array.isArray(d)) return d || {};

    const sanitized = {};
    Object.keys(d).forEach(function(key) {
      if (key.startsWith('_')) return;
      sanitized[key] = d[key];
    });
    return sanitized;
  }

  /**
   * Format tooltip content from data row.
   * Generates HTML string with field names and formatted values.
   *
   * @param {Object} d - Data row bound to SVG element
   * @param {Object} config - Tooltip configuration
   * @param {Array<string>} config.fields - Field names to show (null = all except internals)
   * @param {string} config.formatter - Optional JS function string for custom formatting
   * @param {Object} [ir] - IR object for temporal field detection
   * @returns {string} HTML string for tooltip content
   */
  function format(d, config, ir) {
    // Path geoms (line, area, density, ribbon, smooth, violin) bind an
    // array of points as datum via .datum(pts). Hovering anywhere on the
    // path produces a single tooltip for the path; show the first point's
    // values as representative. Without this, Object.keys(array) returns
    // numeric indices "0","1",… and each d[i] stringifies as "[object Object]".
    //
    // Some geoms wrap each point as {x, y, d} where `d` is the original
    // data row. Unwrap to that row when present so the tooltip shows the
    // ggplot aesthetic columns (colour, fill, group, …) rather than the
    // wrapper's plotting coordinates.
    if (Array.isArray(d)) {
      d = d.length > 0 ? d[0] : {};
    }
    if (d && typeof d === 'object' && d.d && typeof d.d === 'object' && !Array.isArray(d.d)) {
      d = d.d;
    }
    const layerNames = d && d._layerVarNames;
    const layerAesByVar = layerNames && typeof layerNames === 'object'
      ? Object.keys(layerNames).reduce(function(result, aesthetic) {
          const name = layerNames[aesthetic];
          if (typeof name === 'string' && name && !name.startsWith('_') && !aesthetic.startsWith('.')) {
            result[name] = aesthetic === 'color' ? 'colour' : aesthetic;
          }
          return result;
        }, {}) : null;
    const effectiveAesByVar = layerAesByVar || (ir && ir.aes_by_var) || {};
    d = sanitizeTooltipDatum(d);

    // Determine which fields to show. Default prefers the ORIGINAL variable
    // names from the ggplot aes mapping (e.g. "wt", "mpg", "cyl") over the
    // raw aesthetic keys in the row (x, y, colour). Variable names match
    // what users see in their ggplot() call and what the documented per-field
    // formatter API (function(field, value)) is expected to receive.
    let fields;
    if (config.fields) {
      const specifiedFields = Array.isArray(config.fields) ? config.fields : [config.fields];
      fields = specifiedFields.filter(k => !String(k).startsWith('_'));
    } else {
      const internalKeys = ['PANEL', 'group', 'SCALE_X', 'SCALE_Y'];
      const aesByVarLocal = effectiveAesByVar;
      const varNames = Object.keys(aesByVarLocal);
      if (varNames.length > 0) {
        // Use variable names as the primary field list; the lookup below
        // resolves d[varName] via aes_by_var when needed.
        fields = varNames.filter(k => !k.startsWith('_'));
      } else {
        // No aes_by_var (older IR or non-standard layer) — fall back to
        // raw row keys minus internals.
        fields = Object.keys(d).filter(k =>
          !k.startsWith('_') && !internalKeys.includes(k)
        );
      }
    }

    // Custom formatter if provided. Two API shapes are supported (both
    // documented in vignettes/gg2d3.Rmd):
    //   - function(d) -> string : called ONCE with the whole row,
    //     returns the entire tooltip content.
    //   - function(field, value) -> string : called PER field,
    //     returns one line of tooltip content.
    // Arity is detected from customFn.length. The string can be either a
    // full function expression ("function(...) {...}" or "(...) => ...")
    // or a raw body (treated as single-arg `d` for backward compat).
    const customFn = getFormatter(config);

    // Enrich the row so user formatters can refer to ORIGINAL variable
    // names (d.mpg, d.Species) as well as aesthetic names (d.x, d.y, d.colour).
    // For variable names mapped to a discrete aesthetic with a guide,
    // prefer the original factor LABEL (e.g. "setosa") over the resolved
    // aesthetic value (e.g. "#F8766D"). Without this:
    //   - `function(d) { return d.mpg + ' mpg'; }` returns "undefined mpg"
    //   - `d.Species` returns "#F8766D" instead of "setosa"
    const aesByVar = effectiveAesByVar;

    // Pre-build aesthetic → {resolvedValue → label} lookup from discrete guides.
    const aestheticLabelMap = {};
    if (ir && Array.isArray(ir.guides)) {
      ir.guides.forEach(function(g) {
        if (!g || g.type !== 'legend' || !Array.isArray(g.keys)) return;
        const aesthetics = (Array.isArray(g.aesthetics) && g.aesthetics.length)
          ? g.aesthetics
          : (g.aesthetic ? [g.aesthetic] : []);
        g.keys.forEach(function(k) {
          if (!k) return;
          const label = (k.label != null) ? String(k.label)
                       : (k.value != null) ? String(k.value) : null;
          if (label == null) return;
          aesthetics.forEach(function(aes) {
            ['colour', 'color', 'fill', 'shape', 'size', 'alpha', 'linetype'].forEach(function(prop) {
              const v = k[prop];
              if (v == null) return;
              const m = aestheticLabelMap[aes] || (aestheticLabelMap[aes] = {});
              m[String(v)] = label;
            });
          });
        });
      });
    }

    const enriched = Object.assign({}, d);
    Object.keys(aesByVar).forEach(function(varName) {
      if (Object.prototype.hasOwnProperty.call(enriched, varName)) return;
      const aesKey = aesByVar[varName];
      if (!aesKey || !Object.prototype.hasOwnProperty.call(d, aesKey)) return;
      const rawValue = d[aesKey];
      // Prefer factor label over resolved aesthetic value when available
      const labelMap = aestheticLabelMap[aesKey];
      const labeled = (labelMap && rawValue != null && labelMap[String(rawValue)] != null)
        ? labelMap[String(rawValue)]
        : rawValue;
      enriched[varName] = labeled;
    });

    // Whole-row formatter — short-circuit, return its output as-is.
    if (customFn && customFn.length <= 1) {
      try {
        const out = customFn(enriched);
        return out == null ? '' : String(out);
      } catch (e) {
        console.warn('gg2d3: tooltip formatter threw:', e);
      }
    }

    // aesByVar and aestheticLabelMap already built above; reuse.

    // Generate HTML for each field
    const lines = fields.map(field => {
      let aesField = field;
      let value = d[field];
      if (value === undefined && Object.prototype.hasOwnProperty.call(aesByVar, field)) {
        aesField = aesByVar[field];
        value = d[aesField];
      }

      // If this aesthetic has a discrete guide, prefer the factor label
      // over the resolved aesthetic value (e.g. "setosa" not "#F8766D").
      if (aesField && aestheticLabelMap[aesField] != null && value != null) {
        const label = aestheticLabelMap[aesField][String(value)];
        if (label != null) value = label;
      }

      // Per-field formatter (arity >= 2) wins if provided; otherwise
      // default formatting. Whole-row formatter (arity <= 1) was handled
      // above with an early return.
      let formatted;
      if (customFn && customFn.length >= 2) {
        try {
          formatted = customFn(field, value);
        } catch (e) {
          console.warn('gg2d3: tooltip formatter threw:', e);
          formatted = `<strong>${escapeHtml(field)}:</strong> ${escapeHtml(value)}`;
        }
      } else {
        let displayValue = value;
        const temporalScale = getTemporalScale(aesField, ir);
        if (temporalScale && typeof value === 'number') {
          // Format temporal values as dates, not raw milliseconds
          displayValue = formatTemporalValue(value, temporalScale);
        } else if (typeof value === 'number') {
          const axis = /^(x|xmin|xmax|xend|xintercept)$/.test(aesField) ? 'x' :
                       (/^(y|ymin|ymax|yend|yintercept)$/.test(aesField) ? 'y' : null);
          const desc = axis && ir && ir.scales && ir.scales[axis];
          const original = window.gg2d3.scales && desc
            ? window.gg2d3.scales.toDataValue(desc, value) : value;
          displayValue = original == null ? '[inverse unavailable]' : parseFloat(original.toPrecision(4));
        }
        formatted = `<strong>${escapeHtml(field)}:</strong> ${escapeHtml(displayValue)}`;
      }

      return `<div style="margin:1px 0">${formatted}</div>`;
    });

    return lines.join('');
  }

  /**
   * Show tooltip at cursor position with data content.
   *
   * @param {Event} event - Mouse event
   * @param {Object} d - Data row to display
   * @param {Object} config - Tooltip configuration
   */
  function show(event, d, config, ir) {
    const tooltip = getOrCreate();
    tooltip.style('display', 'block');
    tooltip.html(format(d, config, ir));
    position(event, tooltip);
  }

  /**
   * Update tooltip position on mouse move.
   *
   * @param {Event} event - Mouse event
   */
  function move(event) {
    const tooltip = getOrCreate();
    position(event, tooltip);
  }

  /**
   * Hide tooltip.
   */
  function hide() {
    const tooltip = getOrCreate();
    tooltip.style('display', 'none');
  }

  /**
   * Position tooltip with viewport-aware edge detection.
   * Adjusts position to keep tooltip visible when near viewport edges.
   *
   * @param {Event} event - Mouse event with pageX/pageY coordinates
   * @param {d3.selection} tooltipDiv - D3 selection of tooltip div
   */
  function position(event, tooltipDiv) {
    const tooltip = tooltipDiv.node();
    const bounds = tooltip.getBoundingClientRect();
    const offset = 12;  // px from cursor

    let x = event.pageX + offset;
    let y = event.pageY + offset;

    // Check right edge - flip to left of cursor if too close
    if (x + bounds.width > window.innerWidth) {
      x = event.pageX - bounds.width - offset;
    }

    // Check bottom edge - flip above cursor if too close
    if (y + bounds.height > window.innerHeight + window.scrollY) {
      y = event.pageY - bounds.height - offset;
    }

    // Fallback: clamp to prevent going off-screen left or top
    if (x < 0) {
      x = offset;
    }
    if (y < window.scrollY) {
      y = window.scrollY + offset;
    }

    tooltipDiv
      .style('left', x + 'px')
      .style('top', y + 'px');
  }

  /**
   * Export tooltip module API
   */
  window.gg2d3.tooltip = {
    getOrCreate: getOrCreate,
    format: format,
    show: show,
    move: move,
    hide: hide,
    position: position
  };
})();
