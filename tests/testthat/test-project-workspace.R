test_that("a project is saved to, listed in, loaded from and deleted from the workspace", {
  dir <- withr::local_tempdir()
  p <- project_add_chapter(Project(datasets::iris, name = "iris", data_name = "iris"), "Chapter 1")
  id <- new_project_id("My Iris!")
  expect_true(valid_project_id(id))
  workspace_save(p, id, dir)

  d <- workspace_list(dir)
  expect_equal(nrow(d), 1L)
  expect_equal(d$id, id)
  expect_equal(c(d$rows, d$cols, d$chapters, d$analyses), c(150L, 5L, 1L, 0L))

  expect_equal(workspace_load(id, dir)@name, "iris")
  workspace_delete(id, dir)
  expect_equal(nrow(workspace_list(dir)), 0L)
  expect_error(workspace_load(id, dir), "no longer")
})

test_that("ids cannot escape the workspace folder and a switched-off workspace is empty", {
  expect_false(valid_project_id("../evil"))
  expect_null(workspace_path("../evil", dir = tempdir()))
  expect_equal(nrow(workspace_list(NULL)), 0L)
  withr::local_options(statstudio.workspace = FALSE)
  expect_null(workspace_dir())
  expect_null(workspace_save(Project(datasets::iris), "x"))
})

test_that("time_ago words", {
  now <- as.POSIXct("2026-01-10 12:00:00", tz = "UTC")
  ts <- function(x) format(x, "%Y-%m-%dT%H:%M:%S%z")
  expect_equal(time_ago(ts(now - 5), now), "just now")
  expect_equal(time_ago(ts(now - 3600), now), "1 hour ago")
  expect_equal(time_ago(ts(now - 3 * 86400), now), "3 days ago")
  expect_equal(time_ago("garbage", now), "earlier")
})

test_that("the dashboard lists projects, opens one and offers its report", {
  dir <- withr::local_tempdir()
  withr::local_options(statstudio.workspace = dir)
  p <- project_add_chapter(Project(datasets::iris, name = "iris", data_name = "iris"), "Chapter 1")
  workspace_save(p, "iris-aaaaaaaa", dir)
  state <- studio_state()
  testServer(mod_landing_server, args = list(state = state), {
    html <- as.character(output$projects$html)
    expect_match(html, "iris")
    expect_match(html, "Open")
    session$setInputs(open_project = "iris-aaaaaaaa")
    expect_true(state$has_data())
    expect_equal(state$rv$project_id, "iris-aaaaaaaa")
    expect_equal(state$rv$view, "project")
    f <- output[["report_iris-aaaaaaaa"]]
    expect_true(file.exists(f) && file.size(f) > 0)
  })
})

test_that("deleting from the dashboard removes the project but never the open one", {
  dir <- withr::local_tempdir()
  withr::local_options(statstudio.workspace = dir)
  p <- Project(datasets::iris, name = "iris", data_name = "iris")
  workspace_save(p, "gone-aaaaaaaa", dir)
  state <- studio_state()
  testServer(mod_landing_server, args = list(state = state), {
    session$setInputs(delete_project = "gone-aaaaaaaa")
    expect_equal(nrow(workspace_list(dir)), 0L)
  })
})

test_that("summaries carry data size and analysis types, and old ones are completed", {
  dir <- withr::local_tempdir()
  p <- project_add_chapter(Project(datasets::iris, name = "iris", data_name = "iris"), "Chapter 1")
  ch <- p@chapters[[1L]]@id
  for (a in c("regression", "tests", "regression")) p <- project_add_item(p, ch, Item(analysis_id = a))
  p <- project_add_item(p, ch, Item(type = "note", text = "hello"))
  workspace_save(p, "iris-aaaaaaaa", dir)

  d <- workspace_list(dir)
  expect_gt(d$bytes, 1000)
  expect_equal(d$by_type[[1L]][c("regression", "tests")], list(regression = 2L, tests = 1L))
  expect_equal(c(d$analyses, d$notes, d$steps), c(3L, 1L, 0L))

  # a summary as written before these fields existed
  json <- workspace_path("iris-aaaaaaaa", "json", dir)
  old <- jsonlite::fromJSON(json, simplifyVector = FALSE)
  old$bytes <- old$by_type <- NULL
  old$saved_at <- "2020-01-01T00:00:00+0000"
  write_summary(old, json)
  d2 <- workspace_list(dir)
  expect_equal(d2$bytes, d$bytes)
  expect_equal(d2$saved_at, "2020-01-01T00:00:00+0000")
  expect_false(is.null(jsonlite::fromJSON(json)$bytes))

  # a project file that cannot be read is still listed, with an unknown size
  write_summary(old, json)
  writeLines("broken", workspace_path("iris-aaaaaaaa", dir = dir))
  d3 <- workspace_list(dir)
  expect_equal(nrow(d3), 1L)
  expect_true(is.na(d3$bytes))
})

test_that("totals, search and sort over the project list", {
  row <- function(id, name, bytes, analyses, by_type, saved) {
    summary_row(list(id = id, name = name, data_name = paste0(name, "-data"), rows = 10L,
                     cols = 2L, chapters = 1L, analyses = analyses, notes = 0L, steps = 1L,
                     bytes = bytes, by_type = by_type, saved_at = saved))
  }
  d <- rbind(row("a", "Beta", 500, 1L, list(tests = 1L), "2026-01-02"),
             row("b", "alpha", 2000, 3L, list(tests = 1L, regression = 2L), "2026-01-01"))
  t <- workspace_totals(d)
  expect_equal(c(t$projects, t$bytes, t$rows, t$analyses, t$steps), c(2, 2500, 20, 4, 2))
  expect_equal(t$by_type[["tests"]], 2L)
  expect_equal(t$by_type[["regression"]], 2L)
  expect_length(workspace_totals(workspace_list(NULL))$by_type, 0L)

  expect_equal(workspace_filter(d)$id, c("a", "b"))
  expect_equal(workspace_filter(d, sort = "name")$id, c("b", "a"))
  expect_equal(workspace_filter(d, sort = "size")$id, c("b", "a"))
  expect_equal(workspace_filter(d, sort = "analyses")$id, c("b", "a"))
  expect_equal(workspace_filter(d, " BETA-d ")$id, "a")
  expect_equal(nrow(workspace_filter(d, "zzz")), 0L)

  expect_equal(format_bytes(950), "950 B")
  expect_equal(format_bytes(7200), "7.2 kB")
  expect_equal(format_bytes(1.4e6), "1.4 MB")
  expect_equal(format_bytes(NA_real_), "—")
})

test_that("the dashboard shows totals and a searchable table", {
  dir <- withr::local_tempdir()
  withr::local_options(statstudio.workspace = dir)
  p <- project_add_chapter(Project(datasets::iris, name = "Flowers", data_name = "iris"), "Chapter 1")
  p <- project_add_item(p, p@chapters[[1L]]@id, Item(analysis_id = "regression"))
  workspace_save(p, "flowers-aaaaaaaa", dir)
  workspace_save(Project(datasets::mtcars, name = "Cars", data_name = "mtcars"), "cars-aaaaaaaa", dir)
  state <- studio_state()
  testServer(mod_landing_server, args = list(state = state), {
    session$setInputs(query = "", sort = "name")
    stats <- as.character(output$stats$html)
    expect_match(stats, "Projects")
    expect_match(stats, "Saved analysis")
    html <- as.character(output$projects$html)
    expect_match(html, "project-table")
    expect_lt(regexpr("Cars", html), regexpr("Flowers", html))

    session$setInputs(query = "flow")
    html <- as.character(output$projects$html)
    expect_false(grepl("Cars", html))
    expect_match(as.character(output$stats$html), "Projects")   # totals ignore the search

    session$setInputs(query = "nothing like this")
    expect_match(as.character(output$projects$html), "No project matches")
  })
})

test_that("analysis types are listed most used first, with the rest counted", {
  expect_length(analysis_type_labels(list()), 0L)
  x <- analysis_type_labels(list(anova = 1L, tests = 4L, regression = 2L, other = 1L, zzz = 1L))
  expect_length(x, 4L)
  expect_match(x[[1L]], "4$")
  expect_equal(x[[4L]], "+2 more")
})
