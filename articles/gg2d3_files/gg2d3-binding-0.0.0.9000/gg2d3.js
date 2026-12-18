HTMLWidgets.widget({
  name: 'gg2d3',
  type: 'output',

  factory: function (el, width, height) {

    // Store IR for resize and update diffing
    let currentIR = null;
    let currentPayload = null;

    function isSfLikeLayer(layer) {
      return layer && ["sf", "sf_text", "sf_label"].indexOf(layer.geom) >= 0;
    }

    function normalizeLayerGeometries(layer) {
      if (!layer || layer.geometries == null) return [];
      return Array.isArray(layer.geometries) ? layer.geometries : [layer.geometries];
    }

    // ---------- renderPanel helper ----------
    function renderPanel(root, parentGroup, panelBox, panelData, ir, theme, convertColor, flip, panelNum, isFaceted) {
      const w = panelBox.w;
      const h = panelBox.h;
      const clipId = panelBox.clipId;

      // Create panel group translated to panel position
      const g = parentGroup.append("g")
        .attr("class", "panel panel-" + panelNum)
        .attr("data-panel", panelNum)
        .attr("transform", "translate(" + panelBox.x + "," + panelBox.y + ")");

      // Clip path definition
      root.select("defs").append("clipPath").attr("id", clipId)
        .append("rect").attr("width", w).attr("height", h);

      // Panel background
      const panelBg = theme.get("panel.background");
      if (panelBg && panelBg.type === "rect" && panelBg.fill) {
        g.append("rect")
          .attr("x", 0).attr("y", 0)
          .attr("width", w).attr("height", h)
          .attr("fill", convertColor(panelBg.fill))
          .attr("stroke", convertColor(panelBg.colour) || "none")
          .attr("stroke-width", panelBg.linewidth || 0);
      }

      const xScaleDesc = window.gg2d3.scales.panelDescriptor(ir, panelData, 'x');
      const yScaleDesc = window.gg2d3.scales.panelDescriptor(ir, panelData, 'y');

      const xScale = window.gg2d3.scales.createScale(xScaleDesc, flip ? [h, 0] : [0, w]);
      const yScale = window.gg2d3.scales.createScale(yScaleDesc, flip ? [0, w] : [h, 0]);

      // Grid - use panel-specific breaks
      const gridMajor = theme.get("grid.major");
      const gridMinor = theme.get("grid.minor");

      const xBreaks = xScaleDesc.breaks;
      const yBreaks = yScaleDesc.breaks;
      const xMinorBreaks = xScaleDesc.minor_breaks;
      const yMinorBreaks = yScaleDesc.minor_breaks;

      // Minor grid
      if (gridMinor && gridMinor.type !== "blank") {
        if (xMinorBreaks || yMinorBreaks) {
          window.gg2d3.theme.drawGrid(g, xScale, flip ? "horizontal" : "vertical", gridMinor, xMinorBreaks, w, h, convertColor);
          window.gg2d3.theme.drawGrid(g, yScale, flip ? "vertical" : "horizontal", gridMinor, yMinorBreaks, w, h, convertColor);
        }
      }

      // Major grid
      if (gridMajor && gridMajor.type !== "blank") {
        window.gg2d3.theme.drawGrid(g, xScale, flip ? "horizontal" : "vertical", gridMajor, xBreaks, w, h, convertColor);
        window.gg2d3.theme.drawGrid(g, yScale, flip ? "vertical" : "horizontal", gridMajor, yBreaks, w, h, convertColor);
      }

      // Clipped group for data
      const gClipped = g.append("g").attr("clip-path", "url(#" + clipId + ")");

      // Color scale (same for all panels)
      const cdesc = ir.scales && ir.scales.color;
      const colorScale = cdesc
        ? (cdesc.type === "continuous"
            ? d3.scaleSequential(d3.interpolateTurbo).domain(d3.extent(cdesc.domain || [0, 1]))
            : d3.scaleOrdinal(d3.schemeTableau10).domain(cdesc.domain || []))
        : function() { return null; };

      // Render layers - filter by PANEL
      let drawn = 0;
      (ir.layers || []).forEach(function(layer) {
        const layerData = layer.data || [];
        const indexedLayerData = layerData.map(function(d, i) {
          const indexed = Object.assign({}, d, { _sourceIndex: i });
          if (layer.var_names != null) indexed._layerVarNames = layer.var_names;
          if (currentPayload.crosstalk_identity === "source") indexed._crosstalkKey = d._crosstalkKey == null ? null : d._crosstalkKey;
          return indexed;
        });
        let filteredLayer;

        // sf layers keep data and geometries as parallel arrays, so facet
        // filtering must preserve the original data/geometry index pairs.
        if (isSfLikeLayer(layer)) {
          const layerGeometries = normalizeLayerGeometries(layer);
          const sfPairs = indexedLayerData.map(function(d, i) {
            return { data: d, geometry: layerGeometries[i] };
          });
          const filteredPairs = isFaceted
            ? sfPairs.filter(function(pair) {
                return pair.data && pair.data.PANEL === panelNum;
              })
            : sfPairs;
          filteredLayer = Object.assign({}, layer, {
            data: filteredPairs.map(function(pair) { return pair.data; }),
            geometries: filteredPairs.map(function(pair) { return pair.geometry; })
          });
        } else {
          // Create a copy of the layer with filtered data for this panel
          const filteredData = isFaceted
            ? indexedLayerData.filter(function(d) { return d.PANEL === panelNum; })
            : indexedLayerData;  // non-faceted: use all data
          filteredLayer = Object.assign({}, layer, { data: filteredData });
        }

        const count = window.gg2d3.geomRegistry.render(
          filteredLayer,
          gClipped,
          xScale,
          yScale,
          { 
            colorScale: colorScale, 
            plotWidth: w, 
            plotHeight: h, 
            flip: flip, 
            coord: ir.coord,
            scales: ir.scales,
            panelData: panelData,
            sfBBox: panelData && panelData.sf_bbox ? panelData.sf_bbox : null
          }
        );
        drawn += count;
      });

      // Panel border (on top of geom layers)
      const panelBorder = theme.get("panel.border");
      if (panelBorder && panelBorder.type === "rect" && panelBorder.colour) {
        g.append("rect")
          .attr("x", 0).attr("y", 0)
          .attr("width", w).attr("height", h)
          .attr("fill", "none")
          .attr("stroke", convertColor(panelBorder.colour))
          .attr("stroke-width", panelBorder.linewidth || 1);
      }

      return drawn;
    }

    /**
     * Render polar (radial/angular) axes and grid.
     */
    function renderPolarAxes(root, ir, layout, theme) {
      const ptToPx = window.gg2d3.constants.ptToPx;
      const convertColor = window.gg2d3.scales.convertColor;
      const panel = layout.panels[0]; // Assume single panel for polar for now
      const center = { x: panel.x + panel.w / 2, y: panel.y + panel.h / 2 };
      const maxRadius = Math.min(panel.w, panel.h) / 2;

      const gridTheme = ir.theme.grid || {};
      const axisText = theme.get("axis.text") || {};

      const coord = ir.coord;
      const thetaAes = coord.theta || "x";
      const rAes = thetaAes === "x" ? "y" : "x";

      const thetaScale = window.gg2d3.scales.createScale(ir.scales[thetaAes], [coord.start, coord.start + coord.direction * 2 * Math.PI]);
      const rScale = window.gg2d3.scales.createScale(ir.scales[rAes], [0, maxRadius]);

      const thetaBreaks = ir.scales[thetaAes].breaks || [];
      const rBreaks = ir.scales[rAes].breaks || [];

      const gridGroup = root.append("g").attr("class", "polar-grid");

      // 1. Draw circular grid lines (radial breaks)
      rBreaks.forEach(d => {
        gridGroup.append("circle")
          .attr("cx", center.x)
          .attr("cy", center.y)
          .attr("r", rScale(d))
          .attr("fill", "none")
          .attr("stroke", convertColor(gridTheme.major && gridTheme.major.colour) || "white")
          .attr("stroke-width", gridTheme.major && gridTheme.major.linewidth || 1);
      });

      // 2. Draw radiating grid lines (angular breaks)
      thetaBreaks.forEach(d => {
        const angle = thetaScale(d);
        const x2 = center.x + maxRadius * Math.sin(angle);
        const y2 = center.y - maxRadius * Math.cos(angle);

        gridGroup.append("line")
          .attr("x1", center.x)
          .attr("y1", center.y)
          .attr("x2", x2)
          .attr("y2", y2)
          .attr("stroke", convertColor(gridTheme.major && gridTheme.major.colour) || "white")
          .attr("stroke-width", gridTheme.major && gridTheme.major.linewidth || 1);

        // 3. Circular labels
        const labelRadius = maxRadius + 10;
        const lx = center.x + labelRadius * Math.sin(angle);
        const ly = center.y - labelRadius * Math.cos(angle);

        const labels = ir.scales[thetaAes].labels || ir.scales[thetaAes].domain;
        const labelText = labels ? (labels[thetaBreaks.indexOf(d)] || d) : d;

        gridGroup.append("text")
          .attr("x", lx)
          .attr("y", ly)
          .attr("text-anchor", "middle")
          .attr("dominant-baseline", "central")
          .style("font-size", axisText.size ? `${ptToPx(axisText.size)}px` : "8.8px")
          .style("fill", convertColor(axisText.colour) || "#4D4D4D")
          .text(labelText);
      });
    }

    // Change the visible SVG label only; keep scale values and full names intact.
    function fitLeftTickLabels(axis, maxWidth) {
      axis.selectAll(".tick text").each(function() {
        const label = this;
        const full = label.textContent;
        if (!full || typeof label.getComputedTextLength !== "function" ||
            label.getComputedTextLength() <= maxWidth) return;

        const parts = typeof Intl.Segmenter === "function"
          ? Array.from(new Intl.Segmenter(undefined, {granularity: "grapheme"}).segment(full), d => d.segment)
          : Array.from(full);
        const ellipsis = "…";
        label.textContent = ellipsis;
        let visible = label.getComputedTextLength() <= maxWidth ? ellipsis : "";
        let low = 1, high = parts.length - 1;
        while (low <= high) {
          const mid = Math.floor((low + high) / 2);
          const candidate = parts.slice(0, mid).join("").trimEnd() + ellipsis;
          label.textContent = candidate;
          if (label.getComputedTextLength() <= maxWidth) {
            visible = candidate;
            low = mid + 1;
          } else {
            high = mid - 1;
          }
        }
        label.textContent = visible;
        label.setAttribute("aria-label", full);
        d3.select(label.parentNode).append("title").text(full);
      });
    }

    // ---------- draw ----------
    function draw(ir, elW, elH) {
      d3.select(el).selectAll("*").interrupt().remove();

      const innerW = elW > 0 ? elW : (ir.width || 640);
      const innerH = elH > 0 ? elH : (ir.height || 400);

      // Get helpers and converters from modules
      const convertColor = window.gg2d3.scales.convertColor;

      // Create theme accessor with deep merge
      const theme = window.gg2d3.theme.createTheme(ir.theme);
      const flip = !!(ir.coord && ir.coord.flip);
      const leftScaleDesc = ir.scales && ir.scales[flip ? "x" : "y"];
      const leftScaleType = String(leftScaleDesc && leftScaleDesc.type || "").toLowerCase();

      // Handle motion preferences
      if (!ir.interactivity) ir.interactivity = {};
      if (!ir.interactivity.transitions) ir.interactivity.transitions = { enabled: true, duration: 500, easing: 'cubic-in-out' };
      
      const prefersReducedMotion = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
      if (prefersReducedMotion) {
        ir.interactivity.transitions.enabled = false;
        ir.interactivity.transitions.duration = 0;
      }

      // Estimate legend dimensions from IR guides
      const legendPosition = (ir.legend && ir.legend.position) || "none";
      const legendDims = (ir.guides && ir.guides.length > 0 && legendPosition !== "none")
        ? window.gg2d3.legend.estimateLegendDimensions(ir.guides, theme, legendPosition)
        : { width: 0, height: 0 };

      // Extract data ranges for coord_fixed
      var xDataRange = 0, yDataRange = 0;
      if (ir.coord && ir.coord.ratio) {
        var xs = ir.scales && ir.scales.x;
        var ys = ir.scales && ir.scales.y;
        if (xs && xs.domain && xs.domain.length === 2) {
          xDataRange = Math.abs(xs.domain[1] - xs.domain[0]);
        }
        if (ys && ys.domain && ys.domain.length === 2) {
          yDataRange = Math.abs(ys.domain[1] - ys.domain[0]);
        }
      }

      // Build layout configuration from IR
      const layoutConfig = {
        width: innerW,
        height: innerH,
        theme: theme,
        boundLeftTickLabels: (!ir.coord || ir.coord.type !== "polar" && ir.coord.type !== "sf") &&
          ["band", "categorical", "ordinal", "discrete", "point"].includes(leftScaleType),
        titles: {
          title: ir.title || null,
          subtitle: ir.subtitle || null,
          caption: ir.caption || null
        },
        axes: {
          x: {
            label: (ir.axes && ir.axes.x && ir.axes.x.label) || null,
            tickLabels: (ir.axes && ir.axes.x && ir.axes.x.tickLabels) || []
          },
          y: {
            label: (ir.axes && ir.axes.y && ir.axes.y.label) || null,
            tickLabels: (ir.axes && ir.axes.y && ir.axes.y.tickLabels) || []
          },
          x2: (ir.axes && ir.axes.x2) || null,
          y2: (ir.axes && ir.axes.y2) || null
        },
        legend: {
          position: (ir.legend && ir.legend.position) || "none",
          width: legendDims.width,
          height: legendDims.height
        },
        coord: {
          type: (ir.coord && ir.coord.type) || "cartesian",
          flip: flip,
          ratio: (ir.coord && ir.coord.ratio) || null,
          xRange: xDataRange,
          yRange: yDataRange
        },
        facets: ir.facets && (ir.facets.type === "wrap" || ir.facets.type === "grid") ? {
          type: ir.facets.type,
          nrow: ir.facets.nrow,
          ncol: ir.facets.ncol,
          layout: ir.facets.layout,
          strips: ir.facets.strips || null,            // facet_wrap
          row_strips: ir.facets.row_strips || null,    // facet_grid
          col_strips: ir.facets.col_strips || null,    // facet_grid
          scales: ir.facets.scales || "fixed",
          spacing: ir.facets.spacing || 7.3
        } : null,
        panels: ir.panels || null
      };

      const layout = window.gg2d3.layout.calculateLayout(layoutConfig);
      const isFaceted = layout.panels && layout.panels.length > 1;
      const isFacetGrid = ir.facets && ir.facets.type === "grid";

      const root = d3.select(el).append("svg").attr("width", innerW).attr("height", innerH);

      // Plot background (full SVG area)
      const plotBg = theme.get("plot.background");
      if (plotBg && plotBg.type === "rect" && plotBg.fill) {
        root.insert("rect", ":first-child")
          .attr("x", 0)
          .attr("y", 0)
          .attr("width", innerW)
          .attr("height", innerH)
          .attr("fill", convertColor(plotBg.fill))
          .attr("stroke", "none");
      }

      // Create defs group for clip paths
      root.append("defs");

      let totalDrawn = 0;

      if (isFaceted) {
        // Multi-panel rendering
        const panelsGroup = root.append("g").attr("class", "panels");

        layout.panels.forEach(function(panelBox) {
          // Find panel data from IR
          const panelData = (ir.panels || []).find(function(p) {
            return p.PANEL === panelBox.PANEL;
          }) || {};

          totalDrawn += renderPanel(
            root, panelsGroup, panelBox, panelData,
            ir, theme, convertColor, flip, panelBox.PANEL, true
          );
        });
      } else {
        // Single-panel rendering (existing behavior)
        const panelBox = {
          x: layout.panel.x,
          y: layout.panel.y,
          w: layout.panel.w,
          h: layout.panel.h,
          clipId: layout.clipId
        };
        const panelData = ir.panels && ir.panels[0] ? ir.panels[0] : {
          x_range: ir.scales && ir.scales.x && ir.scales.x.domain,
          y_range: ir.scales && ir.scales.y && ir.scales.y.domain,
          x_breaks: ir.scales && ir.scales.x && ir.scales.x.breaks,
          y_breaks: ir.scales && ir.scales.y && ir.scales.y.breaks
        };

        totalDrawn = renderPanel(
          root, root, panelBox, panelData,
          ir, theme, convertColor, flip, 1, false
        );
      }

      // Render strip labels (faceted plots only)
      // facet_wrap strips (one per panel per level, positioned above each panel)
      if (!isFacetGrid && isFaceted && layout.strips && layout.strips.length > 0) {
        const stripTheme = window.gg2d3.layout.getStripTheme(theme);

        layout.strips.forEach(function(strip) {
          const stripGroup = root.append("g")
            .attr("class", "strip strip-" + strip.PANEL + " level-" + strip.level);

          // Strip background rectangle
          stripGroup.append("rect")
            .attr("x", strip.x)
            .attr("y", strip.y)
            .attr("width", strip.w)
            .attr("height", strip.h)
            .attr("fill", stripTheme.bgFill)
            .attr("stroke", stripTheme.bgColour || "none")
            .attr("stroke-width", stripTheme.bgLinewidth);

          // Strip label text (centered in strip box)
          stripGroup.append("text")
            .attr("x", strip.x + strip.w / 2)
            .attr("y", strip.y + strip.h / 2)
            .attr("text-anchor", "middle")
            .attr("dominant-baseline", "central")
            .style("font-size", stripTheme.fontSize + "px")
            .style("fill", stripTheme.fontColour)
            .style("font-weight", stripTheme.fontFace === "bold" ? "bold" : "normal")
            .style("font-family", stripTheme.fontFamily)
            .text(strip.label);
        });
      }

      // facet_grid column strips (top of each column, horizontal text)
      if (isFacetGrid && layout.colStrips && layout.colStrips.length > 0) {
        const stripTheme = window.gg2d3.layout.getStripTheme(theme);
        layout.colStrips.forEach(function(strip) {
          const stripGroup = root.append("g")
            .attr("class", "strip strip-col-" + strip.COL + " level-" + strip.level);
          // Background rect
          stripGroup.append("rect")
            .attr("x", strip.x).attr("y", strip.y)
            .attr("width", strip.w).attr("height", strip.h)
            .attr("fill", stripTheme.bgFill)
            .attr("stroke", stripTheme.bgColour || "none")
            .attr("stroke-width", stripTheme.bgLinewidth);
          // Label text (horizontal, centered)
          stripGroup.append("text")
            .attr("x", strip.x + strip.w / 2)
            .attr("y", strip.y + strip.h / 2)
            .attr("text-anchor", "middle")
            .attr("dominant-baseline", "central")
            .style("font-size", stripTheme.fontSize + "px")
            .style("fill", stripTheme.fontColour)
            .style("font-weight", stripTheme.fontFace === "bold" ? "bold" : "normal")
            .style("font-family", stripTheme.fontFamily)
            .text(strip.label);
        });
      }

      // facet_grid row strips (right of each row, rotated text)
      if (isFacetGrid && layout.rowStrips && layout.rowStrips.length > 0) {
        const stripTheme = window.gg2d3.layout.getStripTheme(theme);
        layout.rowStrips.forEach(function(strip) {
          const stripGroup = root.append("g")
            .attr("class", "strip strip-row-" + strip.ROW + " level-" + strip.level);
          // Background rect
          stripGroup.append("rect")
            .attr("x", strip.x).attr("y", strip.y)
            .attr("width", strip.w).attr("height", strip.h)
            .attr("fill", stripTheme.bgFill)
            .attr("stroke", stripTheme.bgColour || "none")
            .attr("stroke-width", stripTheme.bgLinewidth);
          // Label text (rotated -90 degrees, centered in strip area)
          var cx = strip.x + strip.w / 2;
          var cy = strip.y + strip.h / 2;
          stripGroup.append("text")
            .attr("x", cx).attr("y", cy)
            .attr("text-anchor", "middle")
            .attr("dominant-baseline", "central")
            .attr("transform", "rotate(-90," + cx + "," + cy + ")")
            .style("font-size", stripTheme.fontSize + "px")
            .style("fill", stripTheme.fontColour)
            .style("font-weight", stripTheme.fontFace === "bold" ? "bold" : "normal")
            .style("font-family", stripTheme.fontFamily)
            .text(strip.label);
        });
      }

      // Title
      const titleSpec = theme.get("text.title");
      if (ir.title && layout.title.visible) {
        root.append("text")
          .attr("x", layout.title.x)
          .attr("y", layout.title.y)
          .attr("text-anchor", "middle")
          .style("font-size", titleSpec && titleSpec.size ? `${titleSpec.size}px` : "13.2px")
          .style("fill", convertColor(titleSpec && titleSpec.colour) || "black")
          .style("font-weight", titleSpec && titleSpec.face === "bold" ? "bold" : "normal")
          .style("font-family", titleSpec && titleSpec.family || "sans-serif")
          .text(ir.title);
      }

      // Subtitle
      const subtitleSpec = theme.get("text.subtitle");
      if (ir.subtitle && layout.subtitle.visible) {
        root.append("text")
          .attr("x", layout.subtitle.x)
          .attr("y", layout.subtitle.y)
          .attr("text-anchor", "middle")
          .style("font-size", subtitleSpec && subtitleSpec.size ? `${subtitleSpec.size}px` : "11px")
          .style("fill", convertColor(subtitleSpec && subtitleSpec.colour) || "#4D4D4D")
          .style("font-family", subtitleSpec && subtitleSpec.family || "sans-serif")
          .text(ir.subtitle);
      }

      // Caption
      const captionSpec = theme.get("text.caption");
      if (ir.caption && layout.caption.visible) {
        root.append("text")
          .attr("x", layout.caption.x)
          .attr("y", layout.caption.y)
          .attr("text-anchor", "middle")
          .style("font-size", captionSpec && captionSpec.size ? `${captionSpec.size}px` : "8.8px")
          .style("fill", convertColor(captionSpec && captionSpec.colour) || "#4D4D4D")
          .style("font-family", captionSpec && captionSpec.family || "sans-serif")
          .text(ir.caption);
      }

      // Axes - render AFTER data so they appear on top
      // Generic axis theme elements (fallback)
      const axisText = theme.get("axis.text");
      const axisLine = theme.get("axis.line");
      const axisTicks = theme.get("axis.ticks");

      // x/y-specific theme elements with fallback to generic
      const axisTextX = theme.get("axis.text.x") || axisText;
      const axisTextY = theme.get("axis.text.y") || axisText;
      const axisLineX = theme.get("axis.line.x") || axisLine;
      const axisLineY = theme.get("axis.line.y") || axisLine;
      const axisTicksX = theme.get("axis.ticks.x") || axisTicks;
      const axisTicksY = theme.get("axis.ticks.y") || axisTicks;

      // Axis title theme
      const axisTitleSpec = theme.get("axis.title");

      // Extract breaks and transforms for axis tick positioning
      const xBreaks = ir.scales && ir.scales.x && ir.scales.x.breaks;
      const yBreaks = ir.scales && ir.scales.y && ir.scales.y.breaks;
      const xTransform = ir.scales && ir.scales.x && ir.scales.x.transform;
      const yTransform = ir.scales && ir.scales.y && ir.scales.y.transform;

      // Create tick format for transformed scales
      const cleanFormat = d3.format(".4~g");

      if (isFaceted) {
        // Determine free scale mode
        const scalesMode = (ir.facets && ir.facets.scales) || "fixed";
        const isFreeX = scalesMode === "free" || scalesMode === "free_x";
        const isFreeY = scalesMode === "free" || scalesMode === "free_y";

        const maxRow = Math.max.apply(Math, ir.facets.layout.map(function(l) { return l.ROW; }));
        const panelW = layout.panels[0].w;
        const panelH = layout.panels[0].h;

        // Render axes for each panel based on free scale mode
        layout.panels.forEach(function(panelBox) {
          const layoutEntry = ir.facets.layout.find(function(l) { return l.PANEL === panelBox.PANEL; });
          const panelData = (ir.panels || []).find(function(p) { return p.PANEL === panelBox.PANEL; }) || {};
          const isBottomRow = layoutEntry.ROW === maxRow;
          const isLeftCol = layoutEntry.COL === 1;

          // Render x-axis if bottom row OR free_x/free
          if (isBottomRow || isFreeX) {
            // Create per-panel x scale using this panel's domain
            const xScaleDesc = window.gg2d3.scales.panelDescriptor(ir, panelData, 'x');
            const panelXScale = window.gg2d3.scales.createScale(xScaleDesc, flip ? [panelH, 0] : [0, panelW]);

            if (flip) {
              // x-aesthetic is vertical -> LEFT axis
              const ag = root.append("g").attr("class", "axes-group").attr("data-panel", panelBox.PANEL).attr("transform", "translate(" + panelBox.x + "," + panelBox.y + ")");
              const leftAxisGen = d3.axisLeft(panelXScale);

              const panelXBreaks = xScaleDesc.breaks;
              if (panelXBreaks && typeof panelXScale.bandwidth !== "function") {
                leftAxisGen.tickValues(panelXBreaks);
              }
              if (xTransform && xTransform !== "identity" && typeof panelXScale.bandwidth !== "function") {
                leftAxisGen.tickFormat(cleanFormat);
              }
              window.gg2d3.scales.applyAxisFormat(leftAxisGen, panelXBreaks, xScaleDesc);

              const xAxis = ag.append("g").attr("class", "axis axis-left").call(leftAxisGen);
              window.gg2d3.theme.applyAxisStyle(xAxis, axisTextX, axisLineX, axisTicksX);
            } else {
              const ag = root.append("g").attr("class", "axes-group").attr("data-panel", panelBox.PANEL).attr("transform", "translate(" + panelBox.x + "," + (panelBox.y + panelH) + ")");
              const xAxisGen = d3.axisBottom(panelXScale);

              const panelXBreaks = xScaleDesc.breaks;
              if (panelXBreaks && typeof panelXScale.bandwidth !== "function") {
                xAxisGen.tickValues(panelXBreaks);
              }
              if (xTransform && xTransform !== "identity" && typeof panelXScale.bandwidth !== "function") {
                xAxisGen.tickFormat(cleanFormat);
              }
              window.gg2d3.scales.applyAxisFormat(xAxisGen, panelXBreaks, xScaleDesc);

              const xAxis = ag.append("g").attr("class", "axis axis-bottom").call(xAxisGen);
              window.gg2d3.theme.applyAxisStyle(xAxis, axisTextX, axisLineX, axisTicksX);
            }
          }

          // Render y-axis if left column OR free_y/free
          if (isLeftCol || isFreeY) {
            const yScaleDesc = window.gg2d3.scales.panelDescriptor(ir, panelData, 'y');
            const panelYScale = window.gg2d3.scales.createScale(yScaleDesc, flip ? [0, panelW] : [panelH, 0]);

            if (flip) {
              // y-aesthetic is horizontal -> BOTTOM axis
              const ag = root.append("g").attr("class", "axes-group").attr("data-panel", panelBox.PANEL).attr("transform", "translate(" + panelBox.x + "," + (panelBox.y + panelH) + ")");
              const bottomAxisGen = d3.axisBottom(panelYScale);

              const panelYBreaks = yScaleDesc.breaks;
              if (panelYBreaks && typeof panelYScale.bandwidth !== "function") {
                bottomAxisGen.tickValues(panelYBreaks);
              }
              if (yTransform && yTransform !== "identity" && typeof panelYScale.bandwidth !== "function") {
                bottomAxisGen.tickFormat(cleanFormat);
              }
              window.gg2d3.scales.applyAxisFormat(bottomAxisGen, panelYBreaks, yScaleDesc);

              const yAxis = ag.append("g").attr("class", "axis axis-bottom").call(bottomAxisGen);
              window.gg2d3.theme.applyAxisStyle(yAxis, axisTextY, axisLineY, axisTicksY);
            } else {
              const ag = root.append("g").attr("class", "axes-group").attr("data-panel", panelBox.PANEL).attr("transform", "translate(" + panelBox.x + "," + panelBox.y + ")");
              const yAxisGen = d3.axisLeft(panelYScale);

              const panelYBreaks = yScaleDesc.breaks;
              if (panelYBreaks && typeof panelYScale.bandwidth !== "function") {
                yAxisGen.tickValues(panelYBreaks);
              }
              if (yTransform && yTransform !== "identity" && typeof panelYScale.bandwidth !== "function") {
                yAxisGen.tickFormat(cleanFormat);
              }
              window.gg2d3.scales.applyAxisFormat(yAxisGen, panelYBreaks, yScaleDesc);

              const yAxis = ag.append("g").attr("class", "axis axis-left").call(yAxisGen);
              window.gg2d3.theme.applyAxisStyle(yAxis, axisTextY, axisLineY, axisTicksY);
            }
          }
        });
      } else {
        // Single-panel axis rendering
        const w = layout.panel.w;
        const h = layout.panel.h;

        // Create scales for axes
        const axisXScale = window.gg2d3.scales.createScale(ir.scales && ir.scales.x, flip ? [h, 0] : [0, w]);
        const axisYScale = window.gg2d3.scales.createScale(ir.scales && ir.scales.y, flip ? [0, w] : [h, 0]);

        // Axes group positioned at panel location
        const axesGroup = root.append("g")
          .attr("class", "axes-group")
          .attr("data-panel", 1)
          .attr("transform", "translate(" + layout.panel.x + "," + layout.panel.y + ")");

        if (flip) {
          // For flip: xScale is the x-aesthetic mapped to vertical range [h,0] -> LEFT axis
          //           yScale is the y-aesthetic mapped to horizontal range [0,w] -> BOTTOM axis
          const leftAxisGen = d3.axisLeft(axisXScale);
          const bottomAxisGen = d3.axisBottom(axisYScale);

          if (xBreaks && typeof axisXScale.bandwidth !== "function") {
            leftAxisGen.tickValues(xBreaks);
          }
          if (yBreaks && typeof axisYScale.bandwidth !== "function") {
            bottomAxisGen.tickValues(yBreaks);
          }

          if (xTransform && xTransform !== "identity" && typeof axisXScale.bandwidth !== "function") {
            leftAxisGen.tickFormat(cleanFormat);
          }
          if (yTransform && yTransform !== "identity" && typeof axisYScale.bandwidth !== "function") {
            bottomAxisGen.tickFormat(cleanFormat);
          }
          // Temporal axis formatting (overrides tickValues/tickFormat for date/time scales)
          window.gg2d3.scales.applyAxisFormat(leftAxisGen, xBreaks, ir.scales && ir.scales.x);
          window.gg2d3.scales.applyAxisFormat(bottomAxisGen, yBreaks, ir.scales && ir.scales.y);

          const leftAxis = axesGroup.append("g").attr("class", "axis axis-left").call(leftAxisGen);
          const bottomAxis = axesGroup.append("g").attr("class", "axis axis-bottom").attr("transform", "translate(0," + h + ")").call(bottomAxisGen);
          window.gg2d3.theme.applyAxisStyle(leftAxis, axisTextX, axisLineX, axisTicksX);
          window.gg2d3.theme.applyAxisStyle(bottomAxis, axisTextY, axisLineY, axisTicksY);
        } else {
          const xAxisGen = d3.axisBottom(axisXScale);
          const yAxisGen = d3.axisLeft(axisYScale);

          if (xBreaks && typeof axisXScale.bandwidth !== "function") {
            xAxisGen.tickValues(xBreaks);
          }
          if (yBreaks && typeof axisYScale.bandwidth !== "function") {
            yAxisGen.tickValues(yBreaks);
          }

          if (xTransform && xTransform !== "identity" && typeof axisXScale.bandwidth !== "function") {
            xAxisGen.tickFormat(cleanFormat);
          }
          if (yTransform && yTransform !== "identity" && typeof axisYScale.bandwidth !== "function") {
            yAxisGen.tickFormat(cleanFormat);
          }
          // Temporal axis formatting (overrides tickValues/tickFormat for date/time scales)
          window.gg2d3.scales.applyAxisFormat(xAxisGen, xBreaks, ir.scales && ir.scales.x);
          window.gg2d3.scales.applyAxisFormat(yAxisGen, yBreaks, ir.scales && ir.scales.y);

          const xAxis = axesGroup.append("g").attr("class", "axis axis-bottom").attr("transform", "translate(0," + h + ")").call(xAxisGen);
          const yAxis = axesGroup.append("g").attr("class", "axis axis-left").call(yAxisGen);
          window.gg2d3.theme.applyAxisStyle(xAxis, axisTextX, axisLineX, axisTicksX);
          window.gg2d3.theme.applyAxisStyle(yAxis, axisTextY, axisLineY, axisTicksY);
        }
        if (layout.leftTickLabelWidth != null) {
          fitLeftTickLabels(axesGroup.select(".axis-left"), layout.leftTickLabelWidth);
        }
      }

      // Secondary breaks and labels are trained by ggplot2 in built coordinates.
      const secondaryPanels = isFaceted ? layout.panels : [{PANEL:1, x:layout.panel.x, y:layout.panel.y, w:layout.panel.w, h:layout.panel.h}];
      secondaryPanels.forEach(function(box) {
        const data = (ir.panels || []).find(function(p) { return p.PANEL === box.PANEL; }) || {};
        const xDesc = window.gg2d3.scales.panelDescriptor(ir, data, flip ? 'y' : 'x');
        const yDesc = window.gg2d3.scales.panelDescriptor(ir, data, flip ? 'x' : 'y');
        const axes = root.append('g').attr('class','axes-group secondary-axes').attr('data-panel',box.PANEL)
          .attr('transform','translate('+box.x+','+box.y+')');
        function addSecondary(meta, position, desc, range) {
          if (!meta || !meta.enabled) return;
          const values = window.gg2d3.scales.asArray(meta.breaks);
          const labels = window.gg2d3.scales.asArray(meta.labels);
          const format = new Map(values.map(function(value,i) { return [String(value), labels[i]]; }));
          const scale = window.gg2d3.scales.createScale(desc, range);
          const axis = (position === 'top' ? d3.axisTop(scale) : d3.axisRight(scale))
            .tickValues(values).tickFormat(function(value) { return format.get(String(+value)) || format.get(String(value)) || ''; });
          const group = axes.append('g').attr('class','axis axis-'+position);
          if (position === 'right') group.attr('transform','translate('+box.w+',0)');
          group.node().__gg2d3_secondary = {breaks:values, labels:labels};
          group.call(axis);
          window.gg2d3.theme.applyAxisStyle(group, position === 'top' ? axisTextX : axisTextY,
            position === 'top' ? axisLineX : axisLineY, position === 'top' ? axisTicksX : axisTicksY);
        }
        addSecondary(data.x2 || (ir.axes && ir.axes.x2), 'top', xDesc, [0, box.w]);
        addSecondary(data.y2 || (ir.axes && ir.axes.y2), 'right', yDesc, [box.h, 0]);
      });
      if (ir.axes && ir.axes.x2 && ir.axes.x2.label) {
        root.append('text').attr('class','axis-title-secondary-x').attr('x',layout.panel.x+layout.panel.w/2)
          .attr('y',layout.panel.y-35).attr('text-anchor','middle').text(ir.axes.x2.label);
      }
      if (ir.axes && ir.axes.y2 && ir.axes.y2.label) {
        const sx = layout.panel.x+layout.panel.w+45, sy = layout.panel.y+layout.panel.h/2;
        root.append('text').attr('class','axis-title-secondary-y').attr('x',sx).attr('y',sy)
          .attr('text-anchor','middle').attr('transform','rotate(90,'+sx+','+sy+')').text(ir.axes.y2.label);
      }

      // Axis titles
      // ir.axes.x.label and ir.axes.y.label are already swapped for coord_flip in R
      // x label always goes below the bottom axis, y label always goes left of the left axis
      if (ir.coord && ir.coord.type !== "polar") {
        const xTitle = ir.axes && ir.axes.x && ir.axes.x.label;
        if (xTitle && layout.axisLabels.x.visible) {
          root.append("text")
            .attr("x", layout.axisLabels.x.x)
            .attr("y", layout.axisLabels.x.y)
            .attr("text-anchor", "middle")
            .style("font-size", axisTitleSpec && axisTitleSpec.size ? `${axisTitleSpec.size}px` : "11px")
            .style("fill", convertColor(axisTitleSpec && axisTitleSpec.colour) || "black")
            .style("font-family", axisTitleSpec && axisTitleSpec.family || "sans-serif")
            .text(xTitle);
        }

        const yTitle = ir.axes && ir.axes.y && ir.axes.y.label;
        if (yTitle && layout.axisLabels.y.visible) {
          root.append("text")
            .attr("x", layout.axisLabels.y.x)
            .attr("y", layout.axisLabels.y.y)
            .attr("text-anchor", "middle")
            .attr("transform", `rotate(${layout.axisLabels.y.rotation}, ${layout.axisLabels.y.x}, ${layout.axisLabels.y.y})`)
            .style("font-size", axisTitleSpec && axisTitleSpec.size ? `${axisTitleSpec.size}px` : "11px")
            .style("fill", convertColor(axisTitleSpec && axisTitleSpec.colour) || "black")
            .style("font-family", axisTitleSpec && axisTitleSpec.family || "sans-serif")
            .text(yTitle);
        }
      }

      // Render polar axes if applicable
      if (ir.coord && ir.coord.type === "polar") {
        renderPolarAxes(root, ir, layout, theme);
      }

      // Render legends (after panel content, using layout-computed positions)
      if (ir.guides && ir.guides.length > 0 && layout.legend.position !== "none") {
        window.gg2d3.legend.renderLegends(root, ir.guides, layout, theme);
      }

      // An empty layer/panel is valid and must not create a synthetic mark.

    }

    function normalizeIR(ir) {
      const array = window.gg2d3.scales.asArray;
      const normalized = Object.assign({}, ir, {scales:Object.assign({},ir.scales),axes:Object.assign({},ir.axes)});
      ['x','y'].forEach(function(axis) {
        normalized.scales[axis] = window.gg2d3.scales.normalizeDescriptor(ir.scales[axis]);
        if (normalized.axes[axis]) normalized.axes[axis] = Object.assign({},normalized.axes[axis],{tickLabels:array(normalized.axes[axis].tickLabels)});
      });
      normalized.panels = (ir.panels || []).map(function(panel) {
        const copy = Object.assign({},panel);
        ['x','y'].forEach(function(axis) {
          ['range','breaks','minor_breaks','labels'].forEach(function(field) {
            const key = axis+'_'+field;
            if (copy[key] != null) copy[key] = array(copy[key]);
          });
          if (copy[axis+'_scale']) copy[axis+'_scale'] = window.gg2d3.scales.normalizeDescriptor(copy[axis+'_scale']);
        });
        return copy;
      });
      return normalized;
    }

    // One lifecycle for initial render, changed payloads and resize.
    function attachInteractions() {
      const ir = currentIR;
      const interact = ir.interactivity;
      const events = window.gg2d3.events;
      // Reconcile the controller even when the new plot has no guides.
      if (events && events.attachLegend) events.attachLegend(el, {ir:ir});
      const ct = window.gg2d3.crosstalk;
      if (ct) {
        if (currentPayload.crosstalk_key && currentPayload.crosstalk_group) {
          ct.bind(el, currentPayload.crosstalk_key, currentPayload.crosstalk_group);
          if (ct.isAvailable()) ct.init(el, currentPayload.crosstalk_key, currentPayload.crosstalk_group);
        } else if (ct.detach) ct.detach(el);
        ct.initShinyHandlers(el);
      }
      if (events) {
        if (interact.tooltip && interact.tooltip.enabled) events.attachTooltips(el, interact.tooltip, ir);
        if (interact.hover && interact.hover.enabled) events.attachHover(el, interact.hover);
        if (interact.handlers) events.attachHandlers(el, interact.handlers);
      }
      if (interact.zoom && interact.zoom.enabled && window.gg2d3.zoom) {
        const hasSf = (ir.layers || []).some(isSfLikeLayer);
        if (!hasSf) window.gg2d3.zoom.attach(el, interact.zoom, ir);
      }
      if (interact.brush && interact.brush.enabled && window.gg2d3.brush) {
        window.gg2d3.brush.attach(el, interact.brush, ir);
      }
      if (events && events.applyLegendState) events.applyLegendState(el);
    }

    function redraw() {
      if (window.gg2d3.events && window.gg2d3.events.prepareRedraw) window.gg2d3.events.prepareRedraw(el);
      if (window.gg2d3.tooltip) window.gg2d3.tooltip.hide();
      draw(currentIR, width, height);
      attachInteractions();
    }

    // ---------- widget API ----------
    return {
      renderValue: function (x) {
        let ir = (x && x.ir !== undefined) ? x.ir : x;
        if (typeof ir === 'string') {
          try { ir = JSON.parse(ir); } catch (e) { console.error('gg2d3: JSON parse failed:', e); return; }
        }
        if (!ir || !ir.scales) {
          console.warn('gg2d3: invalid IR payload', ir);
          currentIR = null;
          d3.select(el).selectAll('*').remove();
          return;
        }
        if (ir.ir_version != null && ir.ir_version !== 1) {
          throw new Error('gg2d3: Unsupported IR version; regenerate with as_d3_ir()');
        }
        ir = normalizeIR(ir);
        currentPayload = Object.assign({}, x || {});
        if (currentPayload.crosstalk_key != null) currentPayload.crosstalk_key = window.gg2d3.scales.asArray(currentPayload.crosstalk_key);
        if (el.clientWidth > 0) width = el.clientWidth;
        if (el.clientHeight > 0) height = el.clientHeight;
        const interact = Object.assign({}, ir.interactivity || {}, currentPayload.interactivity || {});
        interact.transitions = Object.assign({enabled:true, duration:500, easing:'cubic-in-out'}, interact.transitions || {});
        currentIR = Object.assign({}, ir, {interactivity:interact});
        redraw();
      },
      resize: function (newWidth, newHeight) {
        width = newWidth;
        height = newHeight;
        if (currentIR) redraw();
      }
    };
  }
});
