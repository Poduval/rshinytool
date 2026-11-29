tg_state <- function() {
  state <- studio_state()
  state$set_data(datasets::ToothGrowth, "ToothGrowth")
  state
}

test_that("a dataset becomes a project with one chapter, and overrides reset views", {
  state <- tg_state()
  p <- shiny::isolate(state$rv$project)
  expect_equal(p@data_name, "ToothGrowth")
  expect_length(p@chapters, 1L)
  expect_equal(shiny::isolate(state$rv$active), p@chapters[[1]]@id)
  expect_equal(shiny::isolate(state$rv$view), "overview")

  before <- shiny::isolate(state$rv$reset)
  state$set_override("dose", "categorical")
  expect_equal(shiny::isolate(state$rv$reset), before + 1L)
  expect_true(is.factor(shiny::isolate(state$rv$data)$dose))
  expect_equal(shiny::isolate(state$rv$project)@overrides[["dose"]], "categorical")
})

test_that("ensure_chapter recreates a chapter and repairs a stale active id", {
  state <- tg_state()
  state$update(function(p) project_remove_chapter(p, p@chapters[[1]]@id))
  p <- shiny::isolate(state$rv$project)
  expect_length(p@chapters, 1L)
  expect_equal(shiny::isolate(state$rv$active), p@chapters[[1]]@id)
  state$set_active("c999")
  state$ensure_chapter()
  expect_equal(shiny::isolate(state$rv$active), p@chapters[[1]]@id)
})

test_that("router: project needs data, and entering a wizard starts it clean", {
  shiny::testServer(studio_server, {
    session$setInputs(studio_nav = "project")
    expect_equal(state$rv$view, "landing")
    state$set_data(datasets::iris, "iris")
    session$setInputs(studio_nav = "project")
    expect_equal(state$rv$view, "project")
    session$setInputs(studio_nav = "hub")
    n <- state$rv$reset
    session$setInputs(studio_nav = "wiz-anova")
    expect_equal(state$rv$reset, n + 1L)
  })
})

test_that("running a wizard adds one item to the active chapter, and re-running updates it", {
  state <- tg_state()
  shiny::testServer(mod_wizard_server,
                    args = list(analysis = get_analysis("tests"), state = state), {
    run <- function() {
      session$setInputs(step_go = "1")
      session$setInputs(step_go = "next"); session$setInputs(step_go = "next")
      session$setInputs(step_go = "next")
    }
    session$setInputs(roles = list(x = list("len"), y = list("supp")), opt_test = "t2",
                      opt_alternative = "two.sided", opt_mu = 0, opt_conf = 0.95,
                      opt_var_equal = FALSE)
    run()
    expect_equal(run_state()$status, "ok")
    items <- state$rv$project@chapters[[1]]@items
    expect_length(items, 1L)
    expect_equal(items[[1]]@roles$x, "len")
    expect_equal(items[[1]]@opts$conf, 0.95)

    session$setInputs(opt_conf = 0.9)
    run()
    items <- state$rv$project@chapters[[1]]@items
    expect_length(items, 1L)
    expect_equal(items[[1]]@opts$conf, 0.9)
    expect_equal(run_state()$result@payload$res$test$conf.int |> attr("conf.level"), 0.9)

    state$bump_reset()          # a new visit starts a new analysis
    session$setInputs(roles = list(x = list("len"), y = list("supp")))
    run()
    expect_length(state$rv$project@chapters[[1]]@items, 2L)
  })
})

test_that("the wizard analyses the chapter's filtered rows and says so when the filter is empty", {
  state <- tg_state()
  cid <- shiny::isolate(state$rv$active)
  state$update(function(p) project_set_chapter(p, cid,
    filter = Filter(list(FilterCondition("supp", "==", "VC")))))
  shiny::testServer(mod_wizard_server,
                    args = list(analysis = get_analysis("descriptives"), state = state), {
    session$setInputs(roles = list(vars = list("len"), group = list()),
                      opt_stats = "n", opt_digits = 2)
    session$setInputs(step_go = "next"); session$setInputs(step_go = "next")
    session$setInputs(step_go = "next")
    expect_equal(run_state()$status, "ok")
    expect_equal(nrow(run_state()$result@payload$data), 30L)
  })
  state$update(function(p) project_set_chapter(p, cid,
    filter = Filter(list(FilterCondition("len", ">", 1000)))))
  shiny::testServer(mod_wizard_server,
                    args = list(analysis = get_analysis("descriptives"), state = state), {
    session$setInputs(roles = list(vars = list("len"), group = list()))
    expect_match(issues()[1], "no rows")
  })
})

test_that("project view: filters, chapters, notes and items", {
  state <- tg_state()
  cid <- shiny::isolate(state$rv$active)
  state$update(function(p) project_add_item(p, cid, Item("analysis", "descriptives",
    roles = list(vars = "len"), opts = list(stats = "mean", digits = 2))))
  shiny::testServer(mod_project_server, args = list(state = state), {
    expect_match(output$title, "ToothGrowth")
    expect_match(paste(output$items$html, collapse = ""), "Descriptive statistics")

    # filter
    session$setInputs(f_col = "supp", f_op = "==", f_val = "VC", f_add = 1)
    f <- state$rv$project@chapters[[1]]@filter
    expect_equal(describe_filter(f), "supp = VC")
    expect_equal(output$row_count, "30 of 60 rows")
    session$setInputs(f_col = "len", f_op = ">", f_val = NA, f_add = 2)   # rejected: no value
    expect_length(state$rv$project@chapters[[1]]@filter@conditions, 1L)
    session$setInputs(filter_remove = "1")
    expect_length(state$rv$project@chapters[[1]]@filter@conditions, 0L)
    session$setInputs(f_combine = "or")
    expect_equal(state$rv$project@chapters[[1]]@filter@combine, "or")

    # rename, duplicate, add, select, delete
    session$setInputs(chapter_title = "Overall")
    expect_equal(state$rv$project@chapters[[1]]@title, "Overall")
    session$setInputs(chapter_dup = 1)
    expect_equal(vapply(state$rv$project@chapters, function(ch) ch@title, ""),
                 c("Overall", "Overall (copy)"))
    expect_equal(state$rv$active, state$rv$project@chapters[[2]]@id)
    session$setInputs(chapter_add = 1)
    expect_length(state$rv$project@chapters, 3L)
    session$setInputs(select_chapter = state$rv$project@chapters[[1]]@id)
    expect_equal(state$rv$active, state$rv$project@chapters[[1]]@id)
    session$setInputs(chapter_del = 2)
    expect_length(state$rv$project@chapters, 2L)
    expect_true(state$rv$active %in% vapply(state$rv$project@chapters, function(ch) ch@id, ""))

    # notes and items
    session$setInputs(note_text = "  Remember this  ", note_add = 1)
    ch <- project_get_chapter(state$rv$project, state$rv$active)
    expect_equal(vapply(ch@items, function(i) i@type, ""), c("analysis", "note")[seq_along(ch@items)])
    note <- ch@items[[length(ch@items)]]
    expect_equal(note@text, "Remember this")
    session$setInputs(item_remove = note@id)
    expect_length(project_get_chapter(state$rv$project, state$rv$active)@items, length(ch@items) - 1L)
  })
})

test_that("a project file opened on the landing page replaces the project", {
  p <- Project(datasets::PlantGrowth, "Plants", "PlantGrowth")
  p <- project_add_chapter(p, "Only chapter")
  f <- tempfile(fileext = ".ssproj")
  save_project(p, f)
  state <- studio_state()
  shiny::testServer(mod_landing_server, args = list(state = state), {
    session$setInputs(project_file = data.frame(name = "plants.ssproj", datapath = f))
    expect_equal(state$rv$project@name, "Plants")
    expect_equal(state$rv$view, "project")
    expect_equal(state$rv$active, p@chapters[[1]]@id)
  })
  bad <- tempfile(); writeLines("nope", bad)
  state2 <- studio_state()
  shiny::testServer(mod_landing_server, args = list(state = state2), {
    session$setInputs(project_file = data.frame(name = "x.ssproj", datapath = bad))
    expect_false(state2$has_data())
  })
})

edit_state <- function(roles = list(x = "len", y = "supp")) {
  state <- tg_state()
  cid <- shiny::isolate(state$rv$active)
  state$update(function(p) project_add_item(p, cid, Item("analysis", "tests", roles = roles,
    opts = list(test = "t2", alternative = "two.sided", mu = 0, conf = 0.95, var_equal = FALSE))))
  state
}
first_item <- function(state) shiny::isolate(state$rv$project)@chapters[[1]]@items[[1]]

test_that("open_item selects the chapter, the analysis view and counts re-opens", {
  state <- edit_state()
  cid <- shiny::isolate(state$rv$active)
  iid <- first_item(state)@id
  state$open_item(cid, iid)
  expect_equal(shiny::isolate(state$rv$view), "wiz-tests")
  expect_equal(shiny::isolate(state$rv$edit)$item, iid)
  expect_equal(shiny::isolate(state$rv$edit)$n, 1L)
  state$open_item(cid, iid)
  expect_equal(shiny::isolate(state$rv$edit)$n, 2L)
  state$update(function(p) project_add_item(p, cid, Item("note", text = "n")))
  note <- shiny::isolate(state$rv$project)@chapters[[1]]@items[[2]]@id
  expect_error(state$open_item(cid, note), "Only analyses")
  expect_error(state$open_item(cid, "i99"), "No item")
})

test_that("the project view's Edit button opens the item in its wizard", {
  state <- edit_state()
  iid <- first_item(state)@id
  shiny::testServer(mod_project_server, args = list(state = state), {
    session$setInputs(item_edit = iid)
    expect_equal(state$rv$view, "wiz-tests")
    expect_equal(state$rv$edit$item, iid)
  })
})

test_that("an opened item shows its results, and re-running updates the same item", {
  state <- edit_state()
  state$open_item(shiny::isolate(state$rv$active), first_item(state)@id)
  shiny::testServer(mod_wizard_server,
                    args = list(analysis = get_analysis("tests"), state = state), {
    session$flushReact()          # the observer for the pending edit runs here
    expect_equal(run_state()$status, "ok")
    expect_equal(step(), 4L)
    expect_equal(bound()$item, first_item(state)@id)

    # the browser echoes the restored slots and options back
    session$setInputs(roles = list(x = list("len"), y = list("supp")),
                      opt_test = "t2", opt_alternative = "two.sided", opt_mu = 0,
                      opt_conf = 0.9, opt_var_equal = FALSE)
    session$setInputs(step_go = "3")
    session$setInputs(step_go = "next")
    expect_equal(step(), 4L)
    items <- state$rv$project@chapters[[1]]@items
    expect_length(items, 1L)
    expect_equal(items[[1]]@opts$conf, 0.9)
  })
})

test_that("another analysis' wizard ignores the edit, and a broken item opens on step 1", {
  state <- edit_state(roles = list(x = "no_such_column", y = "supp"))
  state$open_item(shiny::isolate(state$rv$active), first_item(state)@id)
  shiny::testServer(mod_wizard_server,
                    args = list(analysis = get_analysis("anova"), state = state), {
    session$flushReact()
    expect_null(bound())
    expect_equal(run_state()$status, "idle")
  })
  shiny::testServer(mod_wizard_server,
                    args = list(analysis = get_analysis("tests"), state = state), {
    session$flushReact()
    expect_equal(step(), 1L)
    expect_equal(run_state()$status, "error")
    expect_match(run_state()$message, "no_such_column")
    expect_equal(bound()$item, first_item(state)@id)
  })
})

test_that("project view: reorder items and chapters, edit notes", {
  state <- tg_state()
  cid <- shiny::isolate(state$rv$active)
  state$update(function(p) {
    p <- project_add_item(p, cid, Item("note", text = "first"))
    p <- project_add_item(p, cid, Item("note", text = "second"))
    project_add_chapter(p, "Other")
  })
  texts <- function() vapply(project_get_chapter(state$rv$project, cid)@items, function(i) i@text, "")
  shiny::testServer(mod_project_server, args = list(state = state), {
    ids <- vapply(project_get_chapter(state$rv$project, cid)@items, function(i) i@id, "")
    session$setInputs(item_move = paste0(ids[[1]], "|down"))
    expect_equal(texts(), c("second", "first"))
    session$setInputs(item_move = paste0(ids[[1]], "|down"))     # already last: no change
    expect_equal(texts(), c("second", "first"))
    session$setInputs(item_move = paste0(ids[[1]], "|sideways"))  # ignored
    expect_equal(texts(), c("second", "first"))

    session$setInputs(chapter_move = "down")
    expect_equal(vapply(state$rv$project@chapters, function(ch) ch@title, ""), c("Other", "Chapter 1"))
    expect_equal(state$rv$active, cid)                            # still on the same chapter
    session$setInputs(chapter_move = "up")
    expect_equal(state$rv$project@chapters[[1]]@id, cid)

    # edit a note: the editor appears, empty text is refused, cancel keeps the text
    session$setInputs(note_edit = ids[[1]])
    expect_match(paste(output$items$html, collapse = ""), "note_edit_text", fixed = TRUE)
    session$setInputs(note_edit_text = "  ", note_save = 1)
    expect_equal(texts(), c("second", "first"))
    session$setInputs(note_edit_text = "changed", note_cancel = 1)
    expect_equal(texts(), c("second", "first"))
    expect_no_match(paste(output$items$html, collapse = ""), "note_edit_text", fixed = TRUE)

    session$setInputs(note_edit = ids[[1]])
    session$setInputs(note_edit_text = "  rewritten \n text ", note_save = 2)
    expect_equal(texts(), c("second", "rewritten \n text"))   # "first" had moved to position 2
    expect_equal(project_get_chapter(state$rv$project, cid)@items[[2]]@id, ids[[1]])
  })
})

test_that("the report follows the order of chapters and items", {
  p <- Project(datasets::iris, "Order")
  p <- project_add_chapter(p, "Alpha"); p <- project_add_chapter(p, "Beta")
  p <- project_move_chapter(p, p@chapters[[1]]@id, 1L)
  html <- build_report(p)
  expect_lt(regexpr("1. Beta", html, fixed = TRUE), regexpr("2. Alpha", html, fixed = TRUE))
})

test_that("project view: the Move to menu lists other chapters and moves the item", {
  state <- tg_state()
  c1 <- shiny::isolate(state$rv$active)
  state$update(function(p) project_add_item(p, c1, Item("note", text = "movable")))
  shiny::testServer(mod_project_server, args = list(state = state), {
    expect_no_match(paste(output$items$html, collapse = ""), "Move to", fixed = TRUE)  # one chapter only
    state$update(function(p) project_add_chapter(p, "Second"))
    session$flushReact()
    c2 <- state$rv$project@chapters[[2]]@id
    html <- paste(output$items$html, collapse = "")
    expect_match(html, "Move to", fixed = TRUE)
    expect_match(html, "Second", fixed = TRUE)
    iid <- state$rv$project@chapters[[1]]@items[[1]]@id
    session$setInputs(item_to_chapter = paste0(iid, "|", c2))
    expect_length(project_get_chapter(state$rv$project, c1)@items, 0L)
    expect_equal(project_get_chapter(state$rv$project, c2)@items[[1]]@id, iid)
    session$setInputs(item_to_chapter = paste0(iid, "|c99"))          # unknown target: ignored
    session$setInputs(item_to_chapter = "garbage")
    expect_length(project_get_chapter(state$rv$project, c2)@items, 1L)
  })
})
