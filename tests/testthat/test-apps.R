# launcher function name -> directory under inst/
apps <- c(helloWorld = "hello-world", kmeansClustering = "k-means-clustering")

test_that("every launcher is exported", {
  expect_true(all(names(apps) %in% getNamespaceExports("rshinytool")))
})

test_that("every launcher has an installed app directory with app.R", {
  for (dir in apps) {
    app_dir <- system.file(dir, package = "rshinytool")
    expect_true(nzchar(app_dir), info = dir)
    expect_true(file.exists(file.path(app_dir, "app.R")), info = dir)
  }
})

test_that("every app builds a shiny app object", {
  for (dir in apps) {
    app <- shiny::shinyAppDir(system.file(dir, package = "rshinytool"))
    expect_s3_class(app, "shiny.appobj")
  }
})

test_that("launchers run the matching installed app directory", {
  called <- NULL
  testthat::local_mocked_bindings(
    runApp = function(appDir, ...) called <<- c(called, basename(appDir)),
    .package = "rshinytool"
  )
  helloWorld()
  kmeansClustering()
  expect_equal(called, unname(apps))
})

test_that("no unlisted app directories exist in inst/", {
  dirs <- list.dirs(system.file(package = "rshinytool"), recursive = FALSE,
                    full.names = FALSE)
  app_dirs <- dirs[file.exists(file.path(system.file(package = "rshinytool"),
                                         dirs, "app.R"))]
  expect_setequal(app_dirs, unname(apps))
})
