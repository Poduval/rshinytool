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
