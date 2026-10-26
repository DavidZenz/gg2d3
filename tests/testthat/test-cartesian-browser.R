test_that("DOM Cartesian families render finite styled marks and path datums survive zoom", {
  skip_browser_visual_smoke()
  library(ggplot2)
  df <- data.frame(x = 1:4, y = c(2,4,3,5), label = c("<literal>","b","c","d"))
  p <- ggplot(df, aes(x,y))
  cases <- list(
    point = list(p + geom_point(colour = "red"), "circle.geom-point"),
    line = list(p + geom_line(), "path.geom-line"),
    area = list(p + geom_area(), "path.geom-area"),
    ribbon = list(p + geom_ribbon(aes(ymin = y-1, ymax = y+1)), "path.geom-ribbon"),
    density = list(ggplot(mtcars, aes(mpg)) + geom_density(fill="steelblue", colour="black"), "path.geom-density"),
    smooth = list(p + geom_smooth(method = "lm", se = TRUE), "path.geom-smooth"),
    violin = list(ggplot(mtcars, aes(factor(cyl), mpg)) + geom_violin(), "path.geom-violin"),
    bar = list(p + geom_col(), "rect.geom-bar"),
    rect = list(p + geom_rect(aes(xmin=x-.2,xmax=x+.2,ymin=0,ymax=y)), "rect.geom-rect"),
    tile = list(p + geom_tile() + coord_flip(), "rect.geom-rect"),
    text = list(p + geom_text(aes(label=label), angle=15), "text.geom-text"),
    label = list(p + geom_label(aes(label=label)), "g.geom-label"),
    segment = list(p + geom_segment(aes(xend=x+.5,yend=y+.5)), "line.geom-segment"),
    hline = list(p + geom_hline(yintercept=3), "line.geom-hline"),
    vline = list(p + geom_vline(xintercept=2), "line.geom-vline"),
    abline = list(p + geom_abline(slope=1,intercept=0), "line.geom-abline"),
    rug = list(p + geom_rug(), "line.geom-rug"),
    dotplot = list(ggplot(mtcars, aes(mpg)) + geom_dotplot(binwidth=2), "circle.geom-dotplot"),
    boxplot = list(ggplot(mtcars, aes(factor(cyl),mpg)) + geom_boxplot(), "rect.geom-boxplot-box"),
    errorbar = list(p + geom_errorbar(aes(ymin=y-1,ymax=y+1)), "line.interval-line"),
    linerange = list(p + geom_linerange(aes(ymin=y-1,ymax=y+1)), "line.interval-line"),
    pointrange = list(p + geom_pointrange(aes(ymin=y-1,ymax=y+1)), "circle.pointrange-point")
  )
  widgets <- lapply(names(cases), function(name) {
    w <- gg2d3(cases[[name]][[1]], width=500, height=300) |> d3_zoom() |> d3_transitions(duration=0)
    htmltools::div(id=paste0("case-",name), w)
  })
  b <- browser_contract(htmltools::tagList(widgets), "cartesian-contract")
  on.exit(b$session$close(), add=TRUE)
  for (name in names(cases)) {
    selector <- paste0("#case-",name," ",cases[[name]][[2]])
    expect_true(b$js(paste0("(()=>{var marks=Array.from(document.querySelectorAll('",selector,"'));return marks.length>0 && marks.every(n=>n.closest('[clip-path]') && !/NaN|Infinity/.test(Array.from(n.attributes).map(a=>a.value).join(' ')));})()")), info=name)
    if (name %in% c("line","area","ribbon","density","smooth","violin")) {
      path_selectors <- switch(name,
        density = "path.geom-density,path.geom-density-outline",
        smooth = "path.geom-smooth,path.geom-smooth-ribbon", cases[[name]][[2]])
      b$js(paste0("var root=document.querySelector('#case-",name,"'),paths=Array.from(root.querySelectorAll('",path_selectors,"')),before=paths.map(n=>n.getAttribute('d')),p=paths[0].closest('.panel');d3.select(p).call(p.__gg2d3_zoom.behavior.transform,d3.zoomIdentity.scale(2));"))
      b$js("new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve)))")
      expect_true(b$js("paths.every((n,i)=>n.getAttribute('d')!==before[i])"), info=name)
      if (name %in% c("density", "smooth")) expect_true(b$js("paths.length >= 2"), info=name)
    }
  }
  expect_equal(b$js("document.querySelector('#case-point circle.geom-point').getAttribute('fill')"), "red")
  expect_equal(b$js("document.querySelector('#case-text text.geom-text').textContent"), "<literal>")
  expect_true(b$js("document.querySelector('#case-label rect.geom-label-box').getBBox().width>0"))
  finish_browser_contract(b, list(cases = names(cases)))
})
