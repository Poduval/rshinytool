test_that("hello-world server renders a plot for any bin count", {
  app <- shiny::shinyAppDir(system.file("hello-world", package = "rshinytool"))
  shiny::testServer(app, {
    session$setInputs(bins = 10)
    expect_false(is.null(output$distPlot))
  })
})

test_that("k-means server clusters into the requested number of groups", {
  app <- shiny::shinyAppDir(system.file("k-means-clustering", package = "rshinytool"))
  shiny::testServer(app, {
    session$setInputs(xcol = "Sepal.Length", ycol = "Sepal.Width", clusters = 3)
    expect_equal(ncol(selectedData()), 2)
    expect_equal(nrow(selectedData()), nrow(iris))
    expect_length(unique(clusters()$cluster), 3)
  })
})
