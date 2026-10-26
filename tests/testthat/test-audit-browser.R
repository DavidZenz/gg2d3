test_that("audit DOM: updates and resizing retain interactions without duplicate handlers", {
  skip_browser_visual_smoke()
  p <- ggplot2::ggplot(data.frame(x = c(1, 3), y = c(2, 4), g = c("A", "B")),
                      ggplot2::aes(x, y, colour = g)) + ggplot2::geom_point() +
    ggplot2::xlim(0, 10) + ggplot2::ylim(0, 10) + ggplot2::ggtitle("Before")
  w <- gg2d3(p, width = 900, height = 500) |> d3_tooltip() |> d3_hover() |>
    d3_zoom() |> d3_brush(on_brush = "window.auditBrush = selectedData;") |>
    d3_handlers(click = "window.auditClicks=(window.auditClicks||0)+1;window.auditClick=d;") |>
    d3_transitions(duration = 0)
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
  expect_true(js("Number(auditEl.querySelector('circle.geom-point').getAttribute('cx'))>auditOldX"))
  js("var p=auditEl.querySelector('.panel'),b=p.__gg2d3_brush;b.group.call(b.behavior.move,[[0,0],[800,450]]);")
  expect_true(js("Array.isArray(auditBrush) && auditBrush.length>0"))
  s$screenshot(filename = paths$png)
  jsonlite::write_json(list(width = 800, height = 450, marks = 3, clicks = js("auditClicks")), paths$dom_summary, auto_unbox = TRUE)
  jsonlite::write_json(logs(), paths$browser_log, auto_unbox = TRUE)
  assert_no_browser_visual_errors(logs)
})
