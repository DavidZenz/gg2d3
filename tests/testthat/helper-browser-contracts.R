# One live page per contract, with shared evaluation and failure diagnostics.
browser_contract <- function(widget, id) {
  skip_browser_visual_smoke()
  paths <- browser_visual_paths(id)
  if (inherits(widget, "htmlwidget")) htmlwidgets::saveWidget(widget, paths$html, selfcontained = FALSE)
  else htmltools::save_html(widget, paths$html, libdir = paste0(id, "-libs"))
  session <- chromote::ChromoteSession$new(width = 1000, height = 700)
  logs <- browser_visual_console_collector(session)
  tryCatch(session$go_to(browser_visual_file_url(paths$html), delay = 0.2),
           error = function(e) {session$close(); stop(e)})
  js <- function(code) {
    result <- session$Runtime$evaluate(code, returnByValue = TRUE, awaitPromise = TRUE)
    if (!is.null(result$exceptionDetails)) stop(result$exceptionDetails$text)
    result$result$value
  }
  list(session = session, js = js, logs = logs, paths = paths)
}

browser_interaction_widget <- function(plot) {
  gg2d3(plot, width = 900, height = 500) |> d3_tooltip() |> d3_hover() |>
    d3_handlers(click = "window.contractClick=d;", mouseover = "window.contractHover=d;", shiny_id = "contract") |>
    d3_brush(on_brush = "window.contractBrush=selectedData;")
}

browser_exercise_mark <- function(browser, selector) {
  browser$js(paste0("window.Shiny={setInputValue:function(id,value){if(id==='contract') window.contractShiny={id:id,value:value};}};
    var mark=document.querySelector('", selector, "'),panel=mark.closest('.panel'),rect=panel.querySelector('rect');
    mark.dispatchEvent(new MouseEvent('click',{bubbles:true}));
    mark.dispatchEvent(new MouseEvent('mouseover',{bubbles:true,clientX:100,clientY:100}));
    var brush=panel.__gg2d3_brush;
    brush.group.call(brush.behavior.move,[[0,0],[+rect.getAttribute('width'),+rect.getAttribute('height')]]);
    ({click:contractClick,hover:contractHover,shiny:contractShiny,brush:contractBrush,
      tooltip:document.querySelector('.gg2d3-tooltip').textContent})"))
}

expect_public_browser_rows <- function(result) {
  rows <- c(list(result$click, result$hover, result$shiny$value), result$brush)
  expect_true(length(result$brush) > 0)
  expect_true(all(vapply(rows, function(row) is.list(row) && length(row) > 0 &&
    !any(startsWith(names(row), "_")), logical(1))))
  expect_equal(result$shiny$id, "contract")
}

finish_browser_contract <- function(browser, summary) {
  assert_no_browser_visual_errors(browser$logs)
  browser$session$screenshot(filename = browser$paths$png)
  jsonlite::write_json(summary, browser$paths$dom_summary, auto_unbox = TRUE)
  jsonlite::write_json(browser$logs(), browser$paths$browser_log, auto_unbox = TRUE)
}
