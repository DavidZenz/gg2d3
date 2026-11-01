/**
 * gg2d3 Scale Factory Module
 *
 * Creates D3 scale objects from IR scale descriptors.
 * Handles all D3 scale types with edge case handling.
 *
 * @module gg2d3.scales
 */

(function() {
  // Initialize gg2d3 namespace if not exists
  if (typeof window.gg2d3 === 'undefined') {
    window.gg2d3 = {};
  }

  /**
   * Convert R color names to CSS hex values
   * Handles R's grey0-grey100 scale and other color formats
   *
   * @param {string} color - R color string
   * @returns {string} CSS color value
   *
   * @example
   * convertColor('grey50') // '#7F7F7F'
   * convertColor('black')  // 'black'
   */
  /**
   * Translate R strftime format pattern for D3 time format.
   * Strips %Z and %z (timezone directives incompatible with D3).
   * R strftime and D3 timeFormat tokens are ~95% compatible.
   *
   * @param {string} rFormat - R strftime format string
   * @returns {string|null} D3-compatible format string or null
   */
  function translateFormat(rFormat) {
    if (!rFormat) return null;
    return rFormat.replace(/%[Zz]/g, '').trim() || null;
  }

  /**
   * Check if a scale transform indicates temporal data.
   *
   * @param {string} transform - Scale transform value
   * @returns {boolean}
   */
  function isTemporalTransform(transform) {
    return transform === 'date' || transform === 'time' || transform === 'datetime';
  }

  /**
   * Apply temporal tick formatting to an axis generator.
   * Handles format patterns, pre-formatted labels, and Date tickValues.
   *
   * @param {Object} axisGen - D3 axis generator
   * @param {Array} breaks - Tick positions (may be ms timestamps)
   * @param {Object} scaleDesc - IR scale descriptor
   */
  function applyTemporalAxisFormat(axisGen, breaks, scaleDesc) {
    if (!scaleDesc) return;
    scaleDesc = normalizeDescriptor(scaleDesc);
    breaks = breaks == null ? null : asArray(breaks);
    var transform = scaleDesc.transform;
    if (!isTemporalTransform(transform)) return;

    // Convert break values to Date objects for D3 time scale tickValues
    if (breaks && breaks.length) {
      axisGen.tickValues(breaks.map(function(b) { return new Date(b); }));
    }

    // Apply tick format: pre-formatted labels > explicit pattern > D3 auto
    // Preference: ggplot2 pre-formatted labels (most accurate parity)
    if (scaleDesc.labels && scaleDesc.labels.length) {
      var labels = scaleDesc.labels;
      axisGen.tickFormat(function(d, i) { 
        return i < labels.length ? labels[i] : (typeof d.getMonth === 'function' ? d.toLocaleDateString() : String(d)); 
      });
    } else {
      var fmt = translateFormat(scaleDesc.format);
      if (fmt) {
        var useUtc = !scaleDesc.timezone || scaleDesc.timezone === 'UTC';
        axisGen.tickFormat(useUtc ? d3.utcFormat(fmt) : d3.timeFormat(fmt));
      }
      // else: let D3 auto-format with its default multi-scale formatter
    }
  }

  // htmlwidgets auto-unboxes atomic vectors of length one.
  function asArray(value) { return value == null ? [] : (Array.isArray(value) ? value : [value]); }
  function normalizeDescriptor(desc) {
    if (!desc) return desc;
    const result = Object.assign({}, desc);
    ['domain','breaks','minor_breaks','labels'].forEach(function(key) {
      if (result[key] != null) result[key] = asArray(result[key]);
    });
    return result;
  }

  const inverseWarnings = new Set();

  // Numeric bounds on a discrete ggplot axis are positions between category
  // centers. Tile centers keep the existing band-width contract.
  function bandRectBounds(scale, center, lower, upper) {
    const domain = scale.domain();
    if (domain.length && Number.isFinite(lower) && Number.isFinite(upper)) {
      const range = scale.range();
      const step = scale.step() * (range[1] >= range[0] ? 1 : -1);
      const firstCenter = scale(domain[0]) + scale.bandwidth() / 2;
      return [firstCenter + (lower - 1) * step, firstCenter + (upper - 1) * step];
    }
    if (center != null && scale(center) !== undefined) return [scale(center), scale(center)+scale.bandwidth()];
    function position(value) {
      if (value == null || !domain.length) return NaN;
      if (scale(value) !== undefined) return scale(value)+scale.bandwidth()/2;
      const number = Number(value), range = scale.range();
      const step = scale.step() * (range[1] >= range[0] ? 1 : -1);
      return Number.isFinite(number) ? scale(domain[0])+scale.bandwidth()/2+(number-1)*step : NaN;
    }
    return [position(lower),position(upper)];
  }

  function panelDescriptor(ir, panel, axis) {
    const desc = Object.assign({}, ir.scales[axis], panel && panel[axis+'_scale']);
    if (!panel) return normalizeDescriptor(desc);
    if (panel[axis+'_range'] != null) desc.domain = panel[axis+'_range'];
    if (panel[axis+'_breaks'] != null) desc.breaks = panel[axis+'_breaks'];
    if (panel[axis+'_minor_breaks'] != null) desc.minor_breaks = panel[axis+'_minor_breaks'];
    if (panel[axis+'_labels'] != null) desc.labels = panel[axis+'_labels'];
    return normalizeDescriptor(desc);
  }

  function canInvert(desc) {
    if (!desc || desc.position_space !== 'built') return true;
    const supported = !desc.transform || ['identity','log10','log2','log','sqrt','reverse','symlog','date','time','datetime'].includes(desc.transform);
    if (!supported) toDataValue(desc, 0);
    return supported;
  }

  // The scale inverse returns built coordinates; this is the separate
  // conversion to original data units. Never execute serialized R code.
  function toDataValue(desc, value) {
    const v = value instanceof Date ? +value : value;
    if (!desc || desc.position_space !== 'built' || !desc.transform) return v;
    switch (desc.transform) {
      case 'identity': case 'date': case 'time': case 'datetime': return v;
      case 'log10': return Math.pow(10, v);
      case 'log2': return Math.pow(2, v);
      case 'log': return Math.pow(desc.base || Math.E, v);
      case 'sqrt': return v < 0 ? null : v * v;
      case 'reverse': return -v;
      case 'symlog': return 2 * (desc.sigma == null ? 0.5 : desc.sigma) * Math.sinh(v * Math.log(desc.base || Math.E));
      default:
        if (!inverseWarnings.has(desc.transform)) {
          inverseWarnings.add(desc.transform);
          console.warn('gg2d3: inverse conversion is unavailable for transform "' + desc.transform + '"; original-value interactions are unavailable.');
        }
        return null;
    }
  }

  function formatValue(desc, value) {
    if (desc && isTemporalTransform(desc.transform)) {
      const date = new Date(value);
      if (desc.timezone && desc.timezone !== 'UTC') {
        const opts = {timeZone:desc.timezone, year:'numeric', month:'short', day:'numeric'};
        if (desc.transform !== 'date') Object.assign(opts, {hour:'2-digit',minute:'2-digit'});
        return new Intl.DateTimeFormat('en-US', opts).format(date);
      }
      return d3.utcFormat(translateFormat(desc.format) || (desc.transform === 'date' ? '%Y-%m-%d' : '%Y-%m-%d %H:%M'))(date);
    }
    const original = toDataValue(desc, value);
    return original == null || !Number.isFinite(+original) ? '' : d3.format('.4~g')(original);
  }

  function applyAxisFormat(axisGen, breaks, desc) {
    if (!desc) return;
    desc = normalizeDescriptor(desc);
    breaks = breaks == null ? null : asArray(breaks);
    if (isTemporalTransform(desc.transform)) {
      applyTemporalAxisFormat(axisGen, breaks, desc);
      return;
    }
    const categorical = ['categorical','band','ordinal','discrete','point'].includes(desc.type);
    const allPositions = categorical ? (breaks || desc.domain) : breaks;
    const range = desc.continuous_range && asArray(desc.continuous_range);
    const positions = categorical && range && range.length === 2 && allPositions
      ? allPositions.filter(function(value) {
          const index = desc.domain.indexOf(value) + 1;
          return index > 0 && index >= Math.min(range[0], range[1]) && index <= Math.max(range[0], range[1]);
        }) : allPositions;
    if (positions) axisGen.tickValues(positions);
    if (allPositions && desc.labels && allPositions.length === desc.labels.length) {
      const labels = new Map(allPositions.map(function(b,i){return [String(b),desc.labels[i]];}));
      axisGen.tickFormat(function(value){return labels.get(String(value)) || '';});
    } else if (desc.position_space === 'built' && desc.transform && !categorical) {
      axisGen.tickFormat(function(value){return formatValue(desc,value);});
    }
  }

  function convertColor(color) {
    if (!color || typeof color !== 'string') return color;

    // R uses grey0-grey100 scale - convert to hex
    // grey0 = #000000 (black), grey100 = #FFFFFF (white)
    // greyN = RGB(N*2.55, N*2.55, N*2.55)
    const greyMatch = color.match(/^grey(\d+)$/);
    if (greyMatch) {
      const value = parseInt(greyMatch[1]);
      const rgb = Math.round(value * 2.55);
      const hex = rgb.toString(16).padStart(2, '0');
      return `#${hex}${hex}${hex}`;
    }

    return color;
  }

  /**
   * Create a D3 scale from an IR scale descriptor
   *
   * Handles all D3 scale types with edge cases:
   * - Missing descriptor → linear scale with [0,1] domain
   * - Empty domain → use fallback [0,1] or [new Date(0), new Date(1)]
   * - Type detection via type field or transform field
   * - Fallback to type guessing based on domain values
   *
   * @param {Object} desc - Scale descriptor from IR
   * @param {string} desc.type - Scale type (continuous, categorical, log, etc.)
   * @param {string} [desc.transform] - Transform name (alternative to type)
   * @param {string} [desc.trans] - Transform name (alternative to transform)
   * @param {Array} desc.domain - Domain values
   * @param {Array} [desc.range] - Range values (for quantize/quantile/threshold)
   * @param {number} [desc.base] - Log base (for log scales)
   * @param {number} [desc.exponent] - Exponent (for power scales)
   * @param {number} [desc.constant] - Constant (for symlog scales)
   * @param {number} [desc.padding] - Padding (for band/point scales)
   * @param {number} [desc.paddingInner] - Inner padding (for band scales)
   * @param {number} [desc.paddingOuter] - Outer padding (for band scales)
   * @param {number} [desc.align] - Alignment (for band/point scales)
   * @param {Array} range - D3 pixel range [min, max]
   * @returns {Function} D3 scale function
   *
   * Supported scale types:
   * - Continuous: linear, continuous, identity
   * - Log: log, logarithmic, log10, log2
   * - Power: sqrt, square-root, pow, power
   * - Symlog: symlog, sym-log
   * - Time: time, date, datetime, utc, time-utc
   * - Categorical: band, categorical, ordinal, discrete, point
   * - Threshold: quantize, quantile, threshold
   */
  function createScale(desc, range) {
    desc = normalizeDescriptor(desc);
    const rng = Array.isArray(range) ? range : [0, 1];
    if (!desc) return d3.scaleLinear().domain([0, 1]).range(rng);

    const type = typeof desc.type === "string" ? desc.type.toLowerCase() : desc.type;
    const transform = typeof desc.transform === "string"
      ? desc.transform.toLowerCase()
      : (typeof desc.trans === "string" ? desc.trans.toLowerCase() : undefined);
    const domainArr = Array.isArray(desc.domain) ? desc.domain : [];
    const numericValues = domainArr
      .map(d => (typeof d === "number" ? d : +d))
      .filter(v => Number.isFinite(v));
    const hasNumericDomain = domainArr.length && numericValues.length === domainArr.length;
    const numericDomain = numericValues.length ? numericValues : [0, 1];
    const dateDomain = (() => {
      const parsed = domainArr
        .map(d => (d instanceof Date ? d : new Date(d)))
        .filter(d => d instanceof Date && !Number.isNaN(+d));
      return parsed.length ? parsed : [new Date(0), new Date(1)];
    })();

    const buildScale = kind => {
      switch (kind) {
        case "continuous":
        case "linear":
        case "identity":
          return d3.scaleLinear().domain(numericDomain).range(rng);

        case "log":
        case "logarithmic":
        case "log10":
        case "log2": {
          const positive = numericDomain.filter(v => v > 0);
          const domain = positive.length ? positive : [1, 10];
          const scale = d3.scaleLog().domain(domain).range(rng);
          const base = desc.base || (kind === "log2" ? 2 : kind === "log10" ? 10 : null);
          if (base) scale.base(base);
          return scale;
        }

        case "sqrt":
        case "square-root":
          return d3.scaleSqrt().domain(numericDomain).range(rng);

        case "pow":
        case "power": {
          const exponent = [desc.exponent, desc.power, desc.exp]
            .map(v => (v == null ? null : +v))
            .find(v => Number.isFinite(v));
          const scale = d3.scalePow().exponent(exponent != null ? exponent : 1).domain(numericDomain).range(rng);
          return scale;
        }

        case "symlog":
        case "sym-log": {
          const scale = d3.scaleSymlog().domain(numericDomain).range(rng);
          if (desc.constant != null && Number.isFinite(+desc.constant)) scale.constant(+desc.constant);
          return scale;
        }

        case "reverse":
          // Reverse flips the domain direction; still a linear scale
          return d3.scaleLinear().domain([...numericDomain].reverse()).range(rng);

        case "time":
        case "date":
        case "datetime": {
          // Use scaleUtc for consistent rendering (avoids DST issues)
          // unless timezone is explicitly non-UTC
          var useUtc = !desc.timezone || desc.timezone === "UTC";
          var scale = useUtc ? d3.scaleUtc().domain(dateDomain).range(rng)
                             : d3.scaleTime().domain(dateDomain).range(rng);
          // Attach metadata for axis formatting and zoom
          scale.__gg2d3_format = translateFormat(desc.format) || null;
          scale.__gg2d3_timezone = desc.timezone || null;
          scale.__gg2d3_transform = transform || type;
          scale.__gg2d3_labels = desc.labels || null;
          return scale;
        }

        case "utc":
        case "time-utc": {
          var scaleUtc = d3.scaleUtc().domain(dateDomain).range(rng);
          scaleUtc.__gg2d3_format = translateFormat(desc.format) || null;
          scaleUtc.__gg2d3_timezone = desc.timezone || null;
          scaleUtc.__gg2d3_transform = transform || type;
          scaleUtc.__gg2d3_labels = desc.labels || null;
          return scaleUtc;
        }

        case "band":
        case "categorical":
        case "ordinal":
        case "discrete": {
          // ggplot2 discrete positions are integers in an expanded continuous
          // panel range, not a uniformly padded partition of the panel.
          const builtRange = asArray(desc.continuous_range).map(Number);
          if (desc.position_space === 'built' && domainArr.length &&
              builtRange.length === 2 && builtRange.every(Number.isFinite) &&
              builtRange[0] !== builtRange[1]) {
            const band = d3.scaleBand().domain(domainArr).paddingInner(0.1).paddingOuter(0);
            const setNativeRange = band.range.bind(band);
            let physicalRange;
            band.range = function(value) {
              if (!arguments.length) return physicalRange.slice();
              physicalRange = Array.from(value);
              const unit = (physicalRange[1] - physicalRange[0]) / (builtRange[1] - builtRange[0]);
              // The half-band is 0.45 category units (ggplot's default bar
              // width); adding bandwidth/2 yields the exact category center.
              setNativeRange([
                physicalRange[0] + (0.55 - builtRange[0]) * unit,
                physicalRange[0] + (domainArr.length + 0.45 - builtRange[0]) * unit
              ]);
              return band;
            };
            band.copy = function() { return createScale(desc, physicalRange); };
            return band.range(rng);
          }
          const band = d3.scaleBand().domain(domainArr).range(rng);
          if (desc.paddingInner != null || desc.paddingOuter != null) {
            if (desc.paddingInner != null && Number.isFinite(+desc.paddingInner)) band.paddingInner(+desc.paddingInner);
            if (desc.paddingOuter != null && Number.isFinite(+desc.paddingOuter)) band.paddingOuter(+desc.paddingOuter);
          } else if (desc.padding != null && Number.isFinite(+desc.padding)) {
            band.padding(+desc.padding);
          } else {
            band.padding(0.1);
          }
          if (desc.align != null && Number.isFinite(+desc.align)) band.align(+desc.align);
          return band;
        }

        case "point": {
          const point = d3.scalePoint().domain(domainArr).range(rng);
          if (desc.padding != null && Number.isFinite(+desc.padding)) point.padding(+desc.padding);
          if (desc.align != null && Number.isFinite(+desc.align)) point.align(+desc.align);
          return point;
        }

        case "quantize":
          if (Array.isArray(desc.range)) {
            return d3.scaleQuantize().domain(numericDomain).range(desc.range);
          }
          return null;

        case "quantile":
          if (Array.isArray(desc.range)) {
            return d3.scaleQuantile().domain(numericDomain).range(desc.range);
          }
          return null;

        case "threshold":
          if (Array.isArray(desc.range)) {
            return d3.scaleThreshold().domain(numericDomain).range(desc.range);
          }
          return null;

        default:
          return null;
      }
    };

    // ggplot_build() already transformed numeric positions and ranges.
    if (desc.position_space === 'built' && type === 'continuous' && !isTemporalTransform(transform)) {
      return d3.scaleLinear().domain(numericDomain).range(rng);
    }

    // Transform takes priority over type for continuous scales
    if (transform && transform !== 'identity') {
      const fromTransform = buildScale(transform);
      if (fromTransform) return fromTransform;
    }

    const fromType = buildScale(type);
    if (fromType) return fromType;

    if (!domainArr.length) return d3.scaleLinear().domain(numericDomain).range(rng);

    if (hasNumericDomain) {
      return d3.scaleLinear().domain(numericDomain).range(rng);
    }

    // Use paddingOuter for edge spacing (matches ggplot2's 0.6 units)
    // Use paddingInner for spacing between bars
    return d3.scaleBand().domain(domainArr).range(rng)
      .paddingInner(0.2)
      .paddingOuter(0.6);
  }

  /**
   * Convert polar coordinates (radius, angle) to Cartesian (x, y)
   *
   * @param {number} r - Radius value
   * @param {number} theta - Angle value in radians
   * @param {Object} center - {x, y} center point of the panel
   * @returns {Object} {x, y} Cartesian coordinates
   */
  function getPolarCoords(r, theta, center) {
    return {
      x: center.x + r * Math.sin(theta),
      y: center.y - r * Math.cos(theta)
    };
  }

  /**
   * Exported scale factory
   */
  window.gg2d3.scales = {
    asArray: asArray,
    normalizeDescriptor: normalizeDescriptor,
    createScale: createScale,
    bandRectBounds: bandRectBounds,
    panelDescriptor: panelDescriptor,
    canInvert: canInvert,
    toDataValue: toDataValue,
    formatValue: formatValue,
    applyAxisFormat: applyAxisFormat,
    convertColor: convertColor,
    translateFormat: translateFormat,
    isTemporalTransform: isTemporalTransform,
    applyTemporalAxisFormat: applyTemporalAxisFormat,
    getPolarCoords: getPolarCoords
  };
})();
