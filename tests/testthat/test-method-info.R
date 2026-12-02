test_that("every selectable method has an info entry with real R help", {
  roles <- list(x = c("a", "b"), factors = "f")
  cases <- c(
    lapply(unname(test_choices), function(v) method_help_tests(list(test = v), roles)),
    lapply(unname(posthoc_choices), function(v) method_help_anova(list(posthoc_method = v), roles)),
    lapply(c("pearson", "spearman", "kendall"), function(v) method_help_regression(list(method = v), list())),
    list(method_help_regression(list(), list(response = "y")),
         method_help_descriptives(list(), list()), method_help_clustering(list(), list())),
    lapply(names(viz_types), function(v) method_help_visualisation(list(type = v), list())))
  for (entries in cases) {
    expect_gt(length(entries), 0L)
    for (e in entries) {
      expect_true(nzchar(e$title) && nzchar(e$about) && nzchar(e$read) && length(e$check) > 0)
      for (f in e$functions) expect_true(nzchar(r_doc_text(f[[2]], f[[1]]) %||% ""), info = f[[2]])
    }
  }
  expect_null(r_doc_text("no.such.topic"))
  expect_null(method_help_ui(list()))
})

test_that("the wizard's method box follows the selected test", {
  state <- studio_state()
  state$set_data(datasets::ToothGrowth, "ToothGrowth")
  shiny::testServer(mod_wizard_server,
                    args = list(analysis = get_analysis("tests"), state = state), {
    session$setInputs(roles = list(x = list("len"), y = list("supp")), opt_test = "t2")
    expect_match(output$method_help$html, "Two-sample t-test", fixed = TRUE)
    session$setInputs(opt_test = "kruskal")
    expect_match(output$method_help$html, "Kruskal-Wallis test", fixed = TRUE)
  })
})

test_that("notes typed on the results are saved on the item and kept on re-run", {
  state <- studio_state()
  state$set_data(datasets::ToothGrowth, "ToothGrowth")
  shiny::testServer(mod_wizard_server,
                    args = list(analysis = get_analysis("tests"), state = state), {
    session$setInputs(roles = list(x = list("len"), y = list("supp")), opt_test = "t2", comment = "")
    for (i in 1:3) session$setInputs(step_go = "next")
    text_now <- function() shiny::isolate(state$rv$project)@chapters[[1]]@items[[1]]@text
    session$setInputs(comment = "OJ looks higher")
    expect_equal(text_now(), "OJ looks higher")
    session$setInputs(step_go = "back"); session$setInputs(step_go = "next")
    expect_equal(text_now(), "OJ looks higher")
  })
})

test_that("notes on an analysis can be edited on the project page and are exported", {
  p <- Project(datasets::ToothGrowth, name = "p", data_name = "ToothGrowth")
  p <- project_add_chapter(p, "One")
  cid <- p@chapters[[1]]@id
  p <- project_add_item(p, cid, Item("analysis", "tests", roles = list(x = "len", y = "supp"),
                                     opts = list(test = "t2")))
  iid <- p@chapters[[1]]@items[[1]]@id
  state <- studio_state()
  state$set_project(p)
  shiny::testServer(mod_project_server, args = list(state = state), {
    session$setInputs(note_edit = iid)
    session$setInputs(note_edit_text = "<b>My</b> reading\n`r 1 + 1`", note_save = 1)
    expect_match(output$items$html, "Your notes", fixed = TRUE)
    p <<- shiny::isolate(state$rv$project)
    session$setInputs(note_edit = iid)
    session$setInputs(note_edit_text = "", note_save = 2)
    expect_equal(shiny::isolate(state$rv$project)@chapters[[1]]@items[[1]]@text, "")
  })

  html <- build_report(p)
  expect_match(html, "&lt;b&gt;My&lt;/b&gt; reading", fixed = TRUE)
  md <- build_markdown(p, tempfile(), "md")
  expect_match(md, "**Notes**", fixed = TRUE)
  expect_match(md, "> `r 1 + 1`", fixed = TRUE)
  rmd <- build_markdown(p, tempfile(), "rmd")
  expect_match(rmd, "> &#96;r 1 + 1&#96;", fixed = TRUE)
  expect_match(build_script(p), "# Note: <b>My</b> reading", fixed = TRUE)

  f <- tempfile(fileext = ".ssproj")
  on.exit(unlink(f))
  save_project(p, f)
  expect_equal(load_project(f)@chapters[[1]]@items[[1]]@text, p@chapters[[1]]@items[[1]]@text)
})
