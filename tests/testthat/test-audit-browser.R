test_that("audit DOM: updates and resizing retain interactions without duplicate handlers", {
  skip_browser_visual_smoke()
  p <- ggplot2::ggplot(data.frame(x = c(1, 3), y = c(2, 4), g = c("A", "B")),
                      ggplot2::aes(x, y, colour = g)) + ggplot2::geom_point() +
    ggplot2::xlim(0, 10) + ggplot2::ylim(0, 10) + ggplot2::ggtitle("Before")
  w <- gg2d3(p, width = 900, height = 500) |> d3_tooltip(fields = "x") |> d3_hover() |>
    d3_zoom() |> d3_brush(on_brush = "window.auditBrush = selectedData;") |>
    d3_handlers(click = "window.auditClicks=(window.auditClicks||0)+1;window.auditClick=d;") |>
    d3_transitions(duration = 0)
  # The outer tooltip configuration must win over the legacy nested fallback.
  w$x$ir$interactivity <- list(tooltip = list(enabled = FALSE))
  w <- htmlwidgets::onRender(w, "function(el,x){window.auditPayload=x;window.auditEl=el;window.auditInstance=HTMLWidgets.find('#'+el.id);}")
  paths <- browser_visual_paths("audit-lifecycle")
  htmlwidgets::saveWidget(w, paths$html, selfcontained = FALSE)
  s <- chromote::ChromoteSession$new(width = 1000, height = 700)
  on.exit(s$close(), add = TRUE)
  logs <- browser_visual_console_collector(s)
  s$go_to(browser_visual_file_url(paths$html), delay = 0.3)
  js <- function(code) {
    result <- s$Runtime$evaluate(code, returnByValue = TRUE, awaitPromise = TRUE)
    if (!is.null(result$exceptionDetails)) stop(result$exceptionDetails$text)
    result$result$value
  }
  expect_equal(js("document.querySelectorAll('circle.geom-point').length"), 2)
  expect_equal(js("Number(auditEl.querySelector('svg').getAttribute('width'))"), js("auditEl.clientWidth"))
  js("auditInstance.resize(900,500);")
  expect_equal(js("Number(auditEl.querySelector('svg').getAttribute('width'))"), 900)
  expect_equal(js("Number(auditEl.querySelector('svg').getAttribute('height'))"), 500)
  expect_true(js("!!auditEl.querySelector('.panel').__zoom"))
  expect_true(js("!!auditEl.querySelector('.panel').__gg2d3_brush"))
  js("window.auditOldX=Number(auditEl.querySelector('circle.geom-point').getAttribute('cx'));
      gg2d3.events.dispatchLegend(auditEl,'legend:toggle',{key:'colour::B'});
      auditPayload=JSON.parse(JSON.stringify(auditPayload));
      auditPayload.ir.layers[0].data[0].x=9;
      auditPayload.ir.layers[0].data.push(Object.assign({},auditPayload.ir.layers[0].data[0],{x:5,y:5}));
      auditPayload.ir.title='After';auditInstance.renderValue(auditPayload);
      auditInstance.resize(600,300);auditInstance.resize(800,450);")
  expect_equal(js("document.querySelectorAll('circle.geom-point').length"), 3)
  expect_true(js("Array.from(auditEl.querySelectorAll('text')).some(n=>n.textContent==='After')"))
  expect_equal(js("Number(auditEl.querySelector('svg').getAttribute('width'))"), 800)
  expect_equal(js("Number(auditEl.querySelector('svg').getAttribute('height'))"), 450)
  expect_true(js("gg2d3.events.getLegendState(auditEl).persistent.hidden.includes('colour::B')"))
  expect_true(js("!!auditEl.querySelector('.panel').__zoom && !!auditEl.querySelector('.panel').__gg2d3_brush"))
  js("auditEl.querySelector('circle.geom-point').dispatchEvent(new MouseEvent('click',{bubbles:true}));")
  expect_equal(js("auditClicks"), 1)
  expect_equal(js("auditClick.x"), 9)
  js("auditEl.querySelector('circle.geom-point').dispatchEvent(new MouseEvent('mouseover',{bubbles:true,clientX:100,clientY:100}));")
  expect_equal(js("document.querySelector('.gg2d3-tooltip').style.display"), "block")
  js("gg2d3.tooltip.show(new MouseEvent('mousemove',{clientX:100,clientY:100}),{label:'<img src=x onerror=\"window.auditUnsafe=true\">'},{fields:['label']},{});")
  expect_true(js("document.querySelector('.gg2d3-tooltip').querySelector('img')===null"))
  expect_true(js("document.querySelector('.gg2d3-tooltip').textContent.includes('<img') && !window.auditUnsafe"))
  expect_true(js("Number(auditEl.querySelector('circle.geom-point').getAttribute('cx'))>auditOldX"))
  js("var p=auditEl.querySelector('.panel'),b=p.__gg2d3_brush;b.group.call(b.behavior.move,[[0,0],[800,450]]);")
  expect_true(js("Array.isArray(auditBrush) && auditBrush.length>0"))
  s$screenshot(filename = paths$png)
  jsonlite::write_json(list(width = 800, height = 450, marks = 3, clicks = js("auditClicks")), paths$dom_summary, auto_unbox = TRUE)
  jsonlite::write_json(logs(), paths$browser_log, auto_unbox = TRUE)
  js("auditPayload.ir.guides[0].source_variables=['different'];auditInstance.renderValue(auditPayload);")
  expect_false(js("gg2d3.events.getLegendState(auditEl).persistent.hidden.includes('colour::B')"))
  assert_no_browser_visual_errors(logs)
})

test_that("audit DOM: external Crosstalk selection survives redraw and resize", {
  skip_browser_visual_smoke()
  skip_if_not_installed("crosstalk")
  df <- data.frame(x = 1:3, y = 2:4)
  shared <- crosstalk::SharedData$new(df, key = c("a", "b", "c"), group = "audit-linked")
  p <- ggplot2::ggplot(df, ggplot2::aes(x, y)) + ggplot2::geom_point()
  p$data <- shared
  w <- htmlwidgets::onRender(gg2d3(p), "function(el,x){window.auditEl=el;window.auditPayload=x;window.auditInstance=HTMLWidgets.find('#'+el.id);}")
  paths <- browser_visual_paths("audit-linked-lifecycle")
  htmlwidgets::saveWidget(w, paths$html, selfcontained = FALSE)
  s <- chromote::ChromoteSession$new()
  on.exit(s$close(), add = TRUE)
  logs <- browser_visual_console_collector(s)
  s$go_to(browser_visual_file_url(paths$html), delay = 0.1)
  js <- function(code) {
    r <- s$Runtime$evaluate(code, returnByValue = TRUE, awaitPromise = TRUE)
    if (!is.null(r$exceptionDetails)) stop(r$exceptionDetails$text)
    r$result$value
  }
  js("var external=new crosstalk.SelectionHandle('audit-linked');external.set(['b']);var originalHandle=auditEl._gg2d3_crosstalk.sel;
    auditPayload.ir.layers[0].data[1].x=2.5;auditInstance.renderValue(auditPayload);auditInstance.resize(800,450);")
  expect_true(js("originalHandle===auditEl._gg2d3_crosstalk.sel"))
  expect_true(js("gg2d3.events.getLegendState(auditEl).linked.crosstalk.includes('b')"))
  expect_equal(js("Number(auditEl.querySelector('[data-crosstalk-key=\"b\"]').style.opacity)"), 1)
  expect_equal(js("Number(auditEl.querySelector('[data-crosstalk-key=\"a\"]').style.opacity)"), 0.15)
  expect_equal(js("auditEl.querySelector('[data-crosstalk-key=\"b\"]').__data__.x"), 2.5)
  js("delete auditPayload.crosstalk_key;delete auditPayload.crosstalk_group;auditInstance.renderValue(auditPayload);")
  expect_true(js("!auditEl._gg2d3_crosstalk"))
  expect_equal(js("external.value"), list("b"))
  s$screenshot(filename = paths$png)
  jsonlite::write_json(list(selection = js("external.value")), paths$dom_summary, auto_unbox = TRUE)
  assert_no_browser_visual_errors(logs)
})

test_that("audit DOM: transformed and temporal marks match built positions", {
  skip_browser_visual_smoke()
  fixtures <- list(
    log = list(x = c(0.01, 1, 100), scale = ggplot2::scale_x_log10()),
    sqrt = list(x = c(1, 4, 9), scale = ggplot2::scale_x_sqrt()),
    reverse = list(x = c(1, 2, 3), scale = ggplot2::scale_x_reverse()),
    pseudo = list(x = c(-10, 0, 10), scale = ggplot2::scale_x_continuous(trans = scales::pseudo_log_trans(sigma = 2, base = 10))),
    date = list(x = as.Date("2024-01-01") + c(0, 5, 10), scale = ggplot2::scale_x_date()),
    datetime = list(x = as.POSIXct("2024-01-01", tz = "UTC") + c(0, 3600, 7200), scale = ggplot2::scale_x_datetime(timezone = "America/New_York"))
  )
  s <- chromote::ChromoteSession$new(width = 1000, height = 700)
  on.exit(s$close(), add = TRUE)
  logs <- browser_visual_console_collector(s)
  for (name in names(fixtures)) for (flip in c(FALSE, TRUE)) {
    fixture <- fixtures[[name]]
    p <- ggplot2::ggplot(data.frame(x = fixture$x, y = 1:3), ggplot2::aes(x, y)) +
      ggplot2::geom_point() + fixture$scale
    if (flip) p <- p + ggplot2::coord_flip()
    ir <- as_d3_ir(p)
    w <- gg2d3(ir, width = 900, height = 500) |> d3_tooltip() |> d3_zoom() |> d3_transitions(duration = 0)
    paths <- browser_visual_paths(paste0("audit-scale-", name, if (flip) "-flip" else ""))
    htmlwidgets::saveWidget(w, paths$html, selfcontained = FALSE)
    s$go_to(browser_visual_file_url(paths$html), delay = 0.1)
    result <- s$Runtime$evaluate("(()=>{const p=document.querySelector('.panel'),r=p.querySelector('rect');return {width:+r.getAttribute('width'),height:+r.getAttribute('height'),marks:Array.from(p.querySelectorAll('circle.geom-point')).map(n=>({x:+n.getAttribute('cx'),y:+n.getAttribute('cy')}))};})()", returnByValue = TRUE)$result$value
    expect_length(result$marks, 3)
    bx <- vapply(ir$layers[[1]]$data, `[[`, numeric(1), "x")
    by <- vapply(ir$layers[[1]]$data, `[[`, numeric(1), "y")
    nx <- (bx - ir$scales$x$domain[1]) / diff(ir$scales$x$domain)
    ny <- (by - ir$scales$y$domain[1]) / diff(ir$scales$y$domain)
    expected_x <- if (flip) ny * result$width else nx * result$width
    expected_y <- if (flip) (1 - nx) * result$height else (1 - ny) * result$height
    expect_lt(max(abs(vapply(result$marks, `[[`, numeric(1), "x") - expected_x)), 1)
    expect_lt(max(abs(vapply(result$marks, `[[`, numeric(1), "y") - expected_y)), 1)
    s$screenshot(filename = paths$png)
    jsonlite::write_json(result, paths$dom_summary, auto_unbox = TRUE)
  }
  assert_no_browser_visual_errors(logs)
})

test_that("audit DOM: free categorical facets retain labels and panel-local interactions", {
  skip_browser_visual_smoke()
  df <- data.frame(f = c("A", "B", "B"),
                   x = c("apple", "cherry", "date"), y = c(1, 30, 40))
  s <- chromote::ChromoteSession$new(width = 1000, height = 700)
  on.exit(s$close(), add = TRUE)
  logs <- browser_visual_console_collector(s)
  js <- function(code) {
    r <- s$Runtime$evaluate(code, returnByValue = TRUE, awaitPromise = TRUE)
    if (!is.null(r$exceptionDetails)) stop(r$exceptionDetails$text)
    r$result$value
  }
  for (facet in c("wrap", "grid")) {
    p <- ggplot2::ggplot(df, ggplot2::aes(x, y)) + ggplot2::geom_point()
    p <- p + if (facet == "wrap") ggplot2::facet_wrap(~f, scales = "free") else ggplot2::facet_grid(~f, scales = "free_x")
    w <- gg2d3(p, width = 900, height = 500) |> d3_zoom() |> d3_brush() |> d3_transitions(duration = 0)
    paths <- browser_visual_paths(paste0("audit-facets-", facet))
    htmlwidgets::saveWidget(w, paths$html, selfcontained = FALSE)
    s$go_to(browser_visual_file_url(paths$html), delay = 0.1)
    expect_equal(js("Array.from(document.querySelectorAll('.axes-group[data-panel=\"2\"] .axis-bottom .tick text')).map(n=>n.textContent)"), list("cherry", "date"))
    expect_equal(js("document.querySelectorAll('.panel-2 circle.geom-point').length"), 2)
    js("window.Shiny={onInputChange:function(id,bounds){window.auditBounds=bounds;}};HTMLWidgets.shinyMode=true;
        var p2=document.querySelector('.panel-2'),b=p2.__gg2d3_brush,r=p2.querySelector('rect');
        b.group.call(b.behavior.move,[[0,0],[+r.getAttribute('width'),+r.getAttribute('height')]]);
        HTMLWidgets.shinyMode=false;")
    if (facet == "wrap") {
      expect_gt(js("auditBounds.ymin"), 20)
      expect_gt(js("auditBounds.ymax"), 40)
    }
    js("var beforeX=Array.from(document.querySelectorAll('circle.geom-point')).map(n=>+n.getAttribute('cx'));var before=Array.from(document.querySelectorAll('circle.geom-point')).map(n=>+n.getAttribute('cy'));
        var p=document.querySelector('.panel-1');d3.select(p).call(p.__gg2d3_zoom.behavior.transform,d3.zoomIdentity.scale(2));")
    js("new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve)))")
    actual <- unlist(js("Array.from(document.querySelectorAll('circle.geom-point')).map(n=>+n.getAttribute('cy'))"))
    expect_equal(actual, unlist(js("before")) * 2, tolerance = 1e-6)
    expect_equal(unlist(js("Array.from(document.querySelectorAll('circle.geom-point')).map(n=>+n.getAttribute('cx'))")), unlist(js("beforeX")), tolerance = 1e-6)
    expect_equal(js("document.querySelector('.panel-2').__zoom.k"), 2)
    s$screenshot(filename = paths$png)
    jsonlite::write_json(list(marks = actual, zoom = 2), paths$dom_summary, auto_unbox = TRUE)
  }
  assert_no_browser_visual_errors(logs)
})
