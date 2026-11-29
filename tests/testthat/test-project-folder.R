demo_folder_project <- function() {
  p <- Project(datasets::ToothGrowth, name = "Tooth growth", data_name = "ToothGrowth")
  p <- project_add_chapter(p, "Chapter 1")
  project_add_item(p, p@chapters[[1L]]@id, Item("analysis", "descriptives",
    roles = list(vars = "len"), opts = list(stats = "mean", digits = 2)))
}

test_that("the project folder holds the R code, prepared data, report and Quarto file", {
  p <- demo_folder_project()
  zip <- tempfile(fileext = ".zip")
  write_project_folder_zip(p, zip, "qmd")
  files <- utils::unzip(zip, list = TRUE)$Name
  expect_true(all(startsWith(files, "tooth-growth/")))
  for (f in c("tooth-growth.R", "tooth-growth.RData", "tooth-growth-report.html", "tooth-growth.qmd")) {
    expect_true(paste0("tooth-growth/", f) %in% files, info = f)
  }
  out <- withr::local_tempdir()
  utils::unzip(zip, exdir = out)
  env <- new.env()
  load(file.path(out, "tooth-growth", "tooth-growth.RData"), envir = env)
  expect_equal(ls(env), "data")
  expect_equal(dim(env$data), dim(project_data(p)))
  expect_match(paste(readLines(file.path(out, "tooth-growth", "tooth-growth.R"), warn = FALSE), collapse = "\n"),
               "Analysis script", fixed = TRUE)
  expect_match(paste(readLines(file.path(out, "tooth-growth", "tooth-growth.qmd"), warn = FALSE), collapse = "\n"),
               "format:", fixed = TRUE)
})

test_that("R Markdown can replace Quarto, and large data brings its CSV along", {
  p <- Project(data.frame(x = rnorm(30000), y = rnorm(30000)), name = "Big", data_name = "big")
  p <- project_add_chapter(p, "Chapter 1")
  dir <- withr::local_tempdir()
  files <- write_project_folder(p, dir, "rmd")
  expect_true(all(c("big.R", "big.RData", "big-report.html", "big.Rmd", "big.csv") %in% files))
  expect_false("big.qmd" %in% files)
})

test_that("the landing page makes every export from a project card", {
  dir <- withr::local_tempdir()
  withr::local_options(statstudio.workspace = dir)
  state <- studio_state()
  state$set_data(datasets::ToothGrowth, "ToothGrowth", name = "Tooth growth")
  testServer(mod_landing_server, args = list(state = state), {
    html <- as.character(output$projects$html)   # listed at once, before the first autosave
    for (label in c("Tooth growth", "Report (HTML)", "Quarto (.qmd)", "R Markdown (.Rmd)",
                    "Markdown (.md)", "View R code", "Data (CSV)", "Project file (.ssproj)", "New project")) {
      expect_match(html, label, fixed = TRUE)
    }
    pid <- state$rv$project_id
    zip <- output[[paste0("folder_", pid)]]
    expect_true(any(grepl("tooth-growth.RData", utils::unzip(zip, list = TRUE)$Name, fixed = TRUE)))
    csv <- utils::read.csv(output[[paste0("data_", pid)]])
    expect_equal(dim(csv), dim(datasets::ToothGrowth))
    reopened <- load_project(output[[paste0("file_", pid)]])
    expect_equal(reopened@name, "Tooth growth")
  })
})

test_that("a new project needs a name only optionally and starts the data step", {
  state <- studio_state()
  f <- tempfile(fileext = ".csv")
  utils::write.csv(data.frame(a = 1:5, b = c(2, 4, 1, 5, 3)), f, row.names = FALSE)
  testServer(mod_newproject_server, args = list(state = state), {
    session$setInputs(name = "My study", sep = "auto", dec = ".", header = TRUE,
                      file = data.frame(name = "data.csv", datapath = f))
    expect_equal(state$project()@name, "My study")
    expect_equal(state$project()@data_name, "data")
    expect_equal(state$rv$view, "overview")
  })
  state2 <- studio_state()
  testServer(mod_newproject_server, args = list(state = state2), {
    session$setInputs(name = "  ", sep = "auto", dec = ".", header = TRUE,
                      file = data.frame(name = "plants.csv", datapath = f))
    expect_equal(state2$project()@name, "plants")
  })
})

test_that("the router allows the new-project page without data", {
  shiny::testServer(studio_server, {
    session$setInputs(studio_nav = "new")
    expect_equal(state$rv$view, "new")
    session$setInputs(studio_nav = "overview")
    expect_equal(state$rv$view, "landing")
  })
})
