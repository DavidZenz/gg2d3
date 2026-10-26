test_that("the binding redraws all payload changes and reattaches normalized interactions", {
  ctx <- audit_js_context("scales.js")
  binding <- paste(readLines(system.file("htmlwidgets/gg2d3.js", package = "gg2d3")), collapse = "\n")
  binding <- sub("function draw(ir, elW, elH) {",
                 "function draw(ir, elW, elH) { draws.push({ir:ir,width:elW,height:elH}); return;",
                 binding, fixed = TRUE)
  ctx$eval("var definition, draws=[], attached=[];
    var HTMLWidgets={widget:function(d){definition=d;}};
    window.gg2d3.events={attachLegend:function(){},applyLegendState:function(){},
      attachTooltips:function(el,c,ir){attached.push(['tooltip',c,ir]);},
      attachHover:function(){attached.push(['hover']);},attachHandlers:function(){attached.push(['handlers']);}};
    window.gg2d3.zoom={attach:function(){attached.push(['zoom']);}};
    window.gg2d3.brush={attach:function(){attached.push(['brush']);}};")
  ctx$eval(binding)
  ctx$eval("var widget=definition.factory({},900,500);
    var ir={scales:{x:{domain:[0,10]},y:{domain:[0,10]}},layers:[{geom:'point',data:[{x:1,y:1}]}],title:'Before',
      interactivity:{tooltip:{enabled:false}}};
    var outer={tooltip:{enabled:true},hover:{enabled:true},handlers:{click:'x'},zoom:{enabled:true},brush:{enabled:true},transitions:{enabled:false,duration:0}};
    widget.renderValue({ir:ir,interactivity:outer});
    ir=JSON.parse(JSON.stringify(ir)); ir.layers[0].data=[{x:9,y:2},{x:4,y:4}];ir.title='After';
    widget.renderValue({ir:ir,interactivity:outer});widget.resize(600,300);widget.resize(800,450);")
  expect_equal(ctx$get("draws.length"), 4)
  expect_equal(ctx$get("draws[1].ir.title"), "After")
  expect_equal(ctx$get("draws[1].ir.layers[0].data.length"), 2)
  expect_equal(ctx$get("draws[2].width"), 600)
  expect_equal(ctx$get("draws[3].height"), 450)
  expect_equal(ctx$get("attached.length"), 20)
  expect_true(ctx$get("draws[0].ir.interactivity.tooltip.enabled"))
  expect_equal(ctx$get("draws[0].ir.interactivity.transitions.duration"), 0)
  expect_null(ctx$get("ir.interactivity.transitions"))
})

test_that("interaction helpers configure the payload without redundant onRender hooks", {
  p <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point()
  w <- gg2d3(p, width = 900, height = 500) |>
    d3_tooltip() |> d3_hover() |> d3_handlers(click = "console.log(d)") |>
    d3_zoom() |> d3_brush() |> d3_transitions(duration = 0)
  expect_null(w$jsHooks$render)
  expect_equal(w$width, 900)
  expect_equal(w$height, 500)
  expect_equal(sort(names(w$x$interactivity)), sort(c("tooltip", "hover", "handlers", "zoom", "brush", "transitions")))
})
