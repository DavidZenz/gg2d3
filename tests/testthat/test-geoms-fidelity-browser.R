test_that("reference lines and point symbols follow flipped facet coordinates", {
  skip_browser_visual_smoke()
  df <- data.frame(x=c(0,5,10,0,5,10),y=c(0,50,100,0,50,100),
                   panel=rep(c("A","B"),each=3),g=rep(c("square","circle","triangle"),2))
  p <- ggplot2::ggplot(df,ggplot2::aes(x,y,shape=g)) +
    ggplot2::geom_point(size=4,colour="red") + ggplot2::geom_hline(yintercept=50) +
    ggplot2::geom_vline(xintercept=5) + ggplot2::geom_abline(slope=10,intercept=0) +
    ggplot2::scale_shape_manual(values=c(square=15,circle=16,triangle=17)) +
    ggplot2::facet_wrap(~panel) + ggplot2::coord_flip()
  w <- browser_interaction_widget(p) |> d3_zoom() |> d3_transitions(duration=0)
  b <- browser_contract(w,"shape-reference-fidelity")
  on.exit(b$session$close(),add=TRUE)
  js <- b$js
  expect_equal(unlist(js("Array.from(document.querySelectorAll('.panel:first-of-type .geom-point')).map(n=>n.tagName.toLowerCase())")),c("path","circle","path"))
  expect_equal(unlist(js("Array.from(document.querySelectorAll('.panel:first-of-type .geom-point')).map(n=>+n.getAttribute('data-shape'))")),c(15,16,17))
  expect_true(js("(()=>{let p=document.querySelector('.panel'),h=p.querySelector('.geom-hline'),v=p.querySelector('.geom-vline'),a=p.querySelector('.geom-abline'),r=p.querySelector('rect'); return +h.getAttribute('x1')===+h.getAttribute('x2') && +h.getAttribute('y1')===0 && +h.getAttribute('y2')===+r.getAttribute('height') && +v.getAttribute('y1')===+v.getAttribute('y2') && +v.getAttribute('x1')===0 && +v.getAttribute('x2')===+r.getAttribute('width') && !!a && +a.getAttribute('x1')!==+a.getAttribute('x2');})()"))
  expect_equal(js("document.querySelectorAll('.legend-key-shape').length"),3)
  expect_true(js("(()=>{const item=Array.from(document.querySelectorAll('.legend-item')).find(n=>n.textContent.includes('square'));return item.querySelector('.legend-key-shape').getAttribute('d')===document.querySelector('path.geom-point[data-shape=\"15\"]').getAttribute('d');})()"))
  js("gg2d3.events.dispatchLegend(document.querySelector('.gg2d3.html-widget'),'legend:toggle',{key:'shape::square'});")
  expect_equal(js("+document.querySelector('path.geom-point[data-shape=\"15\"]').style.opacity"), 0.05)
  expect_equal(js("+document.querySelector('circle.geom-point[data-shape=\"16\"]').style.opacity"), 1)
  js("gg2d3.events.dispatchLegend(document.querySelector('.gg2d3.html-widget'),'legend:toggle',{key:'shape::square'});")
  result <- browser_exercise_mark(b,"path.geom-point")
  expect_public_browser_rows(result)
  js("var mark=document.querySelector('path.geom-point'), old=mark.getAttribute('transform'),panel=mark.closest('.panel');d3.select(panel).call(panel.__gg2d3_zoom.behavior.transform,d3.zoomIdentity.scale(2));")
  js("new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve)))")
  expect_true(js("old!==mark.getAttribute('transform') && Number.isFinite(+mark.getAttribute('data-cx'))"))
  expect_true(js("(()=>{let p=document.querySelector('.panel'),h=p.querySelector('.geom-hline'),v=p.querySelector('.geom-vline');return +h.getAttribute('x1')===+h.getAttribute('x2') && +v.getAttribute('y1')===+v.getAttribute('y2');})()"))
  finish_browser_contract(b,list(symbols=3,panels=2))

  filled <- ggplot2::ggplot(data.frame(x=1:2,y=1:2,g=c("filled","triangle")),ggplot2::aes(x,y,shape=g)) +
    ggplot2::geom_point(size=4,stroke=2,fill="gold",colour="red",alpha=0.4) +
    ggplot2::scale_shape_manual(values=c(filled=21,triangle=24))
  other <- browser_contract(gg2d3(filled), "shape-filled-legend")
  tryCatch({
    expect_true(other$js("(()=>{const m=document.querySelector('.geom-point[data-shape=\"21\"]');const l=Array.from(document.querySelectorAll('.legend-item')).find(n=>n.textContent.includes('filled')).querySelector('.legend-key-shape');return ['fill','stroke','stroke-width','opacity'].every(k=>m.getAttribute(k)===l.getAttribute(k)) && Math.abs(m.getBBox().width-l.getBBox().width)<0.1;})()"))
    assert_no_browser_visual_errors(other$logs)
  }, finally=other$session$close())
})

test_that("dodged categorical bars use built boundaries with custom expansion", {
  skip_browser_visual_smoke()
  df <- data.frame(x=rep(c("A","B","C"),each=2),y=1:6,g=rep(c("one","two"),3))
  for (flip in c(FALSE,TRUE)) {
    p <- ggplot2::ggplot(df,ggplot2::aes(x,y,fill=g)) +
      ggplot2::geom_col(position=ggplot2::position_dodge(width=.8),width=.6) +
      ggplot2::scale_x_discrete(expand=ggplot2::expansion(add=2))
    if (flip) p <- p + ggplot2::coord_flip()
    built <- ggplot2::ggplot_build(p)
    range <- if (flip) built$layout$panel_params[[1]]$y$continuous_range else built$layout$panel_params[[1]]$x$continuous_range
    widget <- gg2d3(p,width=900,height=500) |> d3_zoom() |> d3_transitions(duration=0)
    b <- browser_contract(widget,paste0("dodged-bars-",flip))
    tryCatch({
      pos <- b$js("(()=>{let p=document.querySelector('.panel'),r=p.querySelector('rect');return {w:+r.getAttribute('width'),h:+r.getAttribute('height'),bars:Array.from(p.querySelectorAll('rect.geom-bar')).map(n=>({x:+n.getAttribute('x'),y:+n.getAttribute('y'),width:+n.getAttribute('width'),height:+n.getAttribute('height')}))};})()")
      n <- if (flip) pos$h else pos$w
      lower <- (built$data[[1]]$xmin-range[1])/diff(range)*n
      upper <- (built$data[[1]]$xmax-range[1])/diff(range)*n
      expected_start <- if (flip) n-upper else lower
      observed <- vapply(pos$bars,function(z)if(flip) z$y else z$x,numeric(1))
      sizes <- vapply(pos$bars,function(z)if(flip) z$height else z$width,numeric(1))
      expect_lt(max(abs(observed-expected_start)),1)
      expect_lt(max(abs(sizes-(upper-lower))),1)
      finish_browser_contract(b,list(bars=length(pos$bars),flip=flip))
    },finally=b$session$close())
  }
})
