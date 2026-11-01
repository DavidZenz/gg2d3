test_that("linked paths preserve every member key through facets and filtering", {
  skip_browser_visual_smoke()
  skip_if_not_installed("crosstalk")
  df <- data.frame(x=c(3,1,4,2), y=c(30,10,40,20), panel=c("A","A","B","B"))
  p <- ggplot2::ggplot(df, ggplot2::aes(x,y)) + ggplot2::geom_line() +
    ggplot2::geom_point(data=function(d)d[c(3,1),], inherit.aes=FALSE, ggplot2::aes(x,y)) +
    ggplot2::geom_point(data=data.frame(x=10,y=20), inherit.aes=FALSE, ggplot2::aes(x,y)) + ggplot2::facet_wrap(~panel)
  p$data <- crosstalk::SharedData$new(df, key=c("C","A","D","B"), group="identity-browser")
  b <- browser_contract(gg2d3(p), "identity-source-keys")
  on.exit(b$session$close(), add=TRUE)
  actual <- b$js("Array.from(document.querySelectorAll('path.geom-line')).map(n=>JSON.parse(n.getAttribute('data-crosstalk-keys')))")
  expect_equal(actual, list(list("A","C"),list("B","D")))
  expect_equal(unlist(b$js("Array.from(document.querySelectorAll('circle.geom-point[data-crosstalk-key]')).map(n=>n.getAttribute('data-crosstalk-key'))")), c("C","D"))
  expect_equal(b$js("document.querySelectorAll('circle.geom-point:not([data-crosstalk-key])').length"), 2)
  b$js("var external=new crosstalk.SelectionHandle('identity-browser');external.set(['D']);")
  expect_equal(unlist(b$js("Array.from(document.querySelectorAll('path.geom-line')).map(n=>+n.style.opacity)")), c(0.15,1))
  finish_browser_contract(b, list(paths=actual))
})

test_that("tooltips use each layer's effective variable names", {
  skip_browser_visual_smoke()
  p <- ggplot2::ggplot(data.frame(a=1:2,b=11:12),ggplot2::aes(a,b)) + ggplot2::geom_point() +
    ggplot2::geom_point(ggplot2::aes(x=b,y=a),colour="red") +
    ggplot2::geom_point(data=data.frame(q=3,r=4),ggplot2::aes(q,r),inherit.aes=FALSE)
  b <- browser_contract(gg2d3(p) |> d3_tooltip(), "identity-tooltip")
  on.exit(b$session$close(), add=TRUE)
  show <- function(index) b$js(paste0("(()=>{var n=document.querySelectorAll('.geom-point')[",index,"];n.dispatchEvent(new MouseEvent('mouseover',{bubbles:true,clientX:100,clientY:100}));return document.querySelector('.gg2d3-tooltip').textContent;})()"))
  text <- show(2)
  expect_match(text, "a: 1", fixed=TRUE)
  expect_match(text, "b: 11", fixed=TRUE)
  text <- show(4)
  expect_match(text, "q: 3", fixed=TRUE)
  expect_match(text, "r: 4", fixed=TRUE)
  expect_false(grepl("a:|b:",text))
  finish_browser_contract(b, list(tooltip=text))

  transformed <- ggplot2::ggplot(data.frame(a=c(.01,1,100),b=c(10,100,1000)),ggplot2::aes(a,b)) +
    ggplot2::geom_point() + ggplot2::geom_point(ggplot2::aes(x=b,y=a)) +
    ggplot2::scale_x_log10() + ggplot2::scale_y_log10()
  second <- browser_contract(gg2d3(transformed) |> d3_tooltip(fields=c("a","b")), "identity-tooltip-transformed")
  tryCatch({
    displayed <- second$js("(()=>{var n=document.querySelectorAll('.geom-point')[3];n.dispatchEvent(new MouseEvent('mouseover',{bubbles:true,clientX:100,clientY:100}));return document.querySelector('.gg2d3-tooltip').textContent;})()")
    expect_match(displayed, "a: 0.01", fixed=TRUE)
    expect_match(displayed, "b: 10", fixed=TRUE)
    assert_no_browser_visual_errors(second$logs)
  }, finally=second$session$close())
})

test_that("linked sf callbacks retain original source attributes", {
  skip_browser_visual_smoke()
  skip_if_not_installed("sf"); skip_if_not_installed("geojsonsf"); skip_if_not_installed("crosstalk")
  data <- sf::st_sf(label = c("first", "second", "third"), panel = c("B", "A", "B"),
    geometry = sf::st_sfc(sf::st_point(c(1,1)), sf::st_point(c(2,2)), sf::st_point(c(3,3)), crs = 4326))
  p <- ggplot2::ggplot(data) + ggplot2::geom_sf(data = function(d) d[c(3,1), ]) + ggplot2::facet_wrap(~panel)
  p$data <- crosstalk::SharedData$new(data, key = c("a", "b", "c"), group = "identity-sf-browser")
  b <- browser_contract(gg2d3(p) |> d3_handlers(click="window.sfIdentity=d;"), "identity-sf")
  on.exit(b$session$close(), add=TRUE)
  actual <- b$js("Array.from(document.querySelectorAll('.geom-sf-point')).map(n=>({key:n.getAttribute('data-crosstalk-key'),label:n.__data__.label}))")
  expect_equal(actual, list(list(key="c",label="third"), list(key="a",label="first")))
  b$js("document.querySelector('.geom-sf-point').dispatchEvent(new MouseEvent('click',{bubbles:true}));")
  expect_equal(b$js("sfIdentity.label"), "third")
  expect_false(b$js("Object.keys(sfIdentity).some(k=>k.startsWith('_'))"))
  finish_browser_contract(b, list(rows=actual))
})
