# The landing-page dashboard: what the totals and the project table show, and
# how they follow the workspace.

dash_project <- function(name, ids = character(), notes = 0L, data = datasets::iris,
                         data_name = "iris") {
  p <- project_add_chapter(Project(data, name = name, data_name = data_name), "Chapter 1")
  ch <- p@chapters[[1L]]@id
  for (a in ids) p <- project_add_item(p, ch, Item(analysis_id = a))
  for (i in seq_len(notes)) p <- project_add_item(p, ch, Item(type = "note", text = "n"))
  p
}

# The <tr> of the table that mentions `name`.
table_row <- function(html, name) {
  rows <- regmatches(html, gregexpr("(?s)<tr[ >].*?</tr>", html, perl = TRUE))[[1L]]
  hit <- grep(name, rows, fixed = TRUE, value = TRUE)
  expect_length(hit, 1L)
  hit
}

test_that("a project without analyses has an empty list of types, also after saving", {
  dir <- withr::local_tempdir()
  s <- project_summary(dash_project("empty"))
  expect_identical(s$by_type, list())
  workspace_save(dash_project("empty"), "empty-aaaaaaaa", dir)
  d <- workspace_list(dir)
  expect_length(d$by_type[[1L]], 0L)
  expect_length(workspace_totals(d)$by_type, 0L)
  expect_equal(workspace_totals(d)$analyses, 0L)
})

test_that("data size grows with the data", {
  expect_gt(project_summary(dash_project("big", data = datasets::airquality[rep(1:153, 20), ]))$bytes,
            project_summary(dash_project("small", data = datasets::airquality))$bytes)
})

test_that("names and counts are worded for people", {
  expect_equal(count_words(1, "chapter"), "1 chapter")
  expect_equal(count_words(0, "note"), "0 notes")
  expect_equal(count_words(12000, "row"), "12,000 rows")
  expect_equal(analysis_label("anova"), get_analysis("anova")@title)
  expect_equal(analysis_label("from-a-newer-version"), "from-a-newer-version")
})

test_that("the totals use singular and plural labels", {
  one <- workspace_totals(summary_row(list(id = "a", chapters = 1L, analyses = 1L, steps = 1L,
                                           by_type = list(anova = 1L), bytes = 10)))
  html <- as.character(landing_stats(one))
  for (label in c(">Project<", ">Saved analysis<", ">Preparation step<", ">Chapter<")) {
    expect_match(html, label, fixed = TRUE)
  }
  none <- as.character(landing_stats(workspace_totals(workspace_list(NULL))))
  expect_match(none, ">Projects<", fixed = TRUE)
  expect_match(none, "None saved yet", fixed = TRUE)
})

test_that("only a project that is not open can be deleted from its row", {
  d <- rbind(summary_row(list(id = "open-aaaaaaaa", name = "Opened", bytes = 10)),
             summary_row(list(id = "other-aaaaaaaa", name = "Other")))
  html <- as.character(landing_project_table(d, shiny::NS("landing"), current = "open-aaaaaaaa"))
  opened <- table_row(html, "Opened")
  other <- table_row(html, "Other")
  expect_match(opened, "Continue")
  expect_match(opened, "Open now")
  expect_false(grepl("delete_project", opened))
  expect_match(other, "landing-delete_project")
  expect_false(grepl("Open now", other))
  expect_match(other, "—", fixed = TRUE)   # unknown data size
})

test_that("project and data names are escaped in the table", {
  d <- summary_row(list(id = "x-aaaaaaaa", name = "<script>alert(1)</script>",
                        data_name = "a\"b<i>", bytes = 10))
  html <- as.character(landing_project_table(d, shiny::NS("landing")))
  expect_false(grepl("<script>", html, fixed = TRUE))
  expect_false(grepl("<i>", html, fixed = TRUE))
  expect_match(html, "&lt;script&gt;", fixed = TRUE)
})

test_that("with no projects the page offers a new one and shows no totals", {
  withr::local_options(statstudio.workspace = withr::local_tempdir())
  state <- studio_state()
  shiny::testServer(mod_landing_server, args = list(state = state), {
    expect_match(as.character(output$projects$html), "No projects yet")
    expect_null(output$stats$html)
  })
})

test_that("with the workspace off the open project is still counted", {
  withr::local_options(statstudio.workspace = FALSE)
  state <- studio_state()
  state$set_data(datasets::ToothGrowth, "ToothGrowth", name = "Teeth")
  shiny::testServer(mod_landing_server, args = list(state = state), {
    expect_match(as.character(output$stats$html), "60 rows")
    expect_match(as.character(output$projects$html), "Teeth")
  })
})

test_that("deleting updates the totals, and the open project is refused", {
  dir <- withr::local_tempdir()
  withr::local_options(statstudio.workspace = dir)
  workspace_save(dash_project("Keep", "anova"), "keep-aaaaaaaa", dir)
  workspace_save(dash_project("Drop", c("tests", "tests"), notes = 1L), "drop-aaaaaaaa", dir)
  state <- studio_state()
  shiny::testServer(mod_landing_server, args = list(state = state), {
    expect_match(as.character(output$stats$html), "300 rows")
    session$setInputs(open_project = "keep-aaaaaaaa")
    session$setInputs(delete_project = "keep-aaaaaaaa")
    expect_equal(nrow(workspace_list(dir)), 2L)

    session$setInputs(delete_project = "drop-aaaaaaaa")
    expect_equal(workspace_list(dir)$id, "keep-aaaaaaaa")
    stats <- as.character(output$stats$html)
    expect_match(stats, "150 rows")
    expect_false(grepl(get_analysis("tests")@title, stats, fixed = TRUE))
  })
})

test_that("landing guide styles do not reach the wizard step bar", {
  css <- readLines(system.file("stat-studio", "www", "css", "layout.css", package = "statstudio"))
  # the wizard stepper also uses class "step", so these rules must stay scoped
  expect_length(grep("^\\.step\\b(?!-)", css, perl = TRUE), 0L)
  expect_gt(length(grep("^\\.steps > \\.step", css)), 0L)
})
