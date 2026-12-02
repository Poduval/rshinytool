# Navigation between app pages and project pages, the data library with its
# detail pages, and the Explore tab of a project.

test_that("app pages and project pages have separate navigation", {
  html <- as.character(studio_ui())
  top <- regmatches(html, regexpr('(?s)<nav class="crumbs".*?</nav>', html, perl = TRUE))
  bar <- regmatches(html, regexpr('(?s)<nav class="projectbar-tabs".*?</nav>', html, perl = TRUE))
  views <- function(x) sub('.*="', "", sub('"$', "", regmatches(x, gregexpr('data-view-btn="[a-z]+"', x))[[1L]]))
  expect_equal(views(top), c("landing", "datasets"))
  expect_equal(views(bar), c("overview", "project", "report"))
  expect_match(top, ">Home<", fixed = TRUE)
  expect_match(top, ">Data library<", fixed = TRUE)
  expect_match(bar, ">Analyses<", fixed = TRUE)
})

test_that("a data set page needs no project, and falls back to the library without a choice", {
  shiny::testServer(studio_server, {
    session$setInputs(studio_nav = "dataset")
    expect_equal(state$rv$view, "datasets")
    state$show_dataset("library", "iris")
    expect_equal(state$rv$view, "dataset")
    session$setInputs(studio_nav = "datasets")
    session$setInputs(studio_nav = "dataset")
    expect_equal(state$rv$view, "dataset")
    expect_false(state$has_data())
  })
})

test_that("projects with the same data count as one data set", {
  dir <- withr::local_tempdir()
  save <- function(df, name, data_name, id) {
    workspace_save(Project(df, name = name, data_name = data_name), id, dir)
  }
  save(datasets::iris, "Flowers one", "iris", "one-aaaaaaaa")
  save(datasets::iris, "Flowers two", "iris", "two-aaaaaaaa")
  save(datasets::mtcars, "Cars", "mtcars", "cars-aaaaaaaa")
  d <- workspace_datasets(workspace_list(dir))
  expect_equal(nrow(d), 2L)
  flowers <- d[d$data_name == "iris", ]
  expect_setequal(flowers$project_names[[1L]], c("Flowers one", "Flowers two"))
  expect_equal(workspace_datasets(workspace_list(dir), "two")$data_name, "iris")
  expect_equal(workspace_datasets(workspace_list(dir), "MTC")$data_name, "mtcars")
  expect_equal(nrow(workspace_datasets(workspace_list(dir), "zzz")), 0L)
  expect_equal(nrow(workspace_datasets(workspace_list(NULL))), 0L)
})

test_that("a summary without a data hash is completed", {
  dir <- withr::local_tempdir()
  workspace_save(Project(datasets::iris, name = "i", data_name = "iris"), "i-aaaaaaaa", dir)
  json <- workspace_path("i-aaaaaaaa", "json", dir)
  old <- jsonlite::fromJSON(json, simplifyVector = FALSE)
  old$data_hash <- NULL
  write_summary(old, json)
  expect_equal(workspace_list(dir)$data_hash, hash_data(datasets::iris))
})

test_that("the library lists your data and opens detail pages", {
  dir <- withr::local_tempdir()
  withr::local_options(statstudio.workspace = dir)
  workspace_save(Project(datasets::mtcars, name = "Fuel study", data_name = "mtcars"), "fuel-aaaaaaaa", dir)
  state <- studio_state()
  shiny::testServer(mod_datasets_server, args = list(state = state), {
    session$setInputs(query = "", field = "all")
    expect_match(as.character(output$mine$html), "Fuel study")
    expect_match(as.character(output$cards$html), "View details")
    session$setInputs(view = "not-a-dataset")
    expect_null(state$rv$dataset)
    session$setInputs(view = "iris")
    expect_equal(state$rv$dataset, list(source = "library", id = "iris"))
    session$setInputs(view_mine = "../evil")
    expect_equal(state$rv$dataset$id, "iris")
    session$setInputs(view_mine = "fuel-aaaaaaaa")
    expect_equal(state$rv$dataset, list(source = "project", id = "fuel-aaaaaaaa"))
    expect_equal(state$rv$view, "dataset")
  })
})

test_that("a built-in data set page describes it and starts a project", {
  state <- studio_state()
  state$show_dataset("library", "ToothGrowth")
  shiny::testServer(mod_dataset_server, args = list(state = state), {
    html <- as.character(output$body$html)
    for (x in c("Tooth growth in guinea pigs", "R documentation for this data set", "Columns", "Preview",
                "supp", "Start project with this data")) {
      expect_match(html, x, fixed = TRUE)
    }
    expect_false(grepl("Treat as", html))
    session$setInputs(start = 1)
    expect_equal(state$project()@data_name, "ToothGrowth")
    expect_equal(state$rv$view, "overview")
  })
})

test_that("your own data has a page listing the projects that use it", {
  dir <- withr::local_tempdir()
  withr::local_options(statstudio.workspace = dir)
  df <- data.frame(height = c(1.2, 1.5, 1.7), site = c("a", "b", "a"))
  workspace_save(Project(df, name = "Field work", data_name = "plants"), "field-aaaaaaaa", dir)
  state <- studio_state()
  state$show_dataset("project", "field-aaaaaaaa")
  shiny::testServer(mod_dataset_server, args = list(state = state), {
    html <- as.character(output$body$html)
    for (x in c("plants", "Used in", "Field work", "height")) expect_match(html, x, fixed = TRUE)
    session$setInputs(open_project = "field-aaaaaaaa")
    expect_equal(state$project()@name, "Field work")
    expect_equal(state$rv$view, "project")
  })
})

test_that("a data set that is gone says so", {
  withr::local_options(statstudio.workspace = withr::local_tempdir())
  expect_null(dataset_detail("library", "nope"))
  state <- studio_state()
  state$show_dataset("project", "gone-aaaaaaaa")
  shiny::testServer(mod_dataset_server, args = list(state = state), {
    expect_match(as.character(output$body$html), "no longer available")
  })
})

test_that("Explore picks a chart from the variable types and draws it", {
  d <- apply_types(datasets::ToothGrowth)
  d$other <- factor(rep(c("p", "q"), length.out = nrow(d)))
  cases <- list(
    list("len", NULL, "Histogram"), list("supp", NULL, "Bar plot"), list("len", "dose", "Scatter plot"),
    list("len", "supp", "Box plot"), list("supp", "len", "Box plot"), list("supp", "other", "Bar plot"),
    list("len", "len", "Histogram"), list("len", "", "Histogram"))
  grDevices::pdf(NULL)
  withr::defer(grDevices::dev.off())
  for (case in cases) {
    info <- paste(case[[1L]], case[[2L]] %||% "-")
    chart <- explore_chart(d, case[[1L]], case[[2L]])
    if (case[[3L]] == "Histogram") {
      expect_identical(chart$plot, chart$result@plots[["Histogram"]], info = info)
    } else {
      expect_equal(names(chart$result@plots), case[[3L]], info = info)
    }
    expect_no_error(chart$plot(chart$result, list()))
  }
  d$none <- NA_real_
  expect_error(explore_chart(d, "none"), "no values")
})

test_that("the Explore tab reports a chart that cannot be drawn", {
  state <- studio_state()
  state$set_data(data.frame(a = c(NA_real_, NA_real_), b = c(1, 2)), "x")
  shiny::testServer(mod_data_explore_server, args = list(state = state), {
    session$setInputs(x = "a", y = "")
    expect_match(as.character(output$message$html), "callout-warn")
  })
})

test_that("the project Data page has its three tabs", {
  html <- as.character(mod_data_overview_ui("o"))
  for (tab in c("overview", "prepare", "explore")) {
    expect_equal(length(gregexpr(sprintf('data-tab="%s"', tab), html)[[1L]]), 2L, info = tab)
  }
})
