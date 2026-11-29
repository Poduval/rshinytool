test_that("the UI contains every view and one wizard per analysis", {
  html <- as.character(studio_ui())
  for (v in studio_views()) {
    expect_match(html, sprintf('data-view="%s"', v), fixed = TRUE, info = v)
  }
  for (f in .studio_css) expect_true(file.exists(file.path(studio_www(), "css", paste0(f, ".css"))), info = f)
  for (f in c(.studio_js, "theme-init")) expect_true(file.exists(file.path(studio_www(), "js", paste0(f, ".js"))), info = f)
})

test_that("each wizard module captures its own analysis", {
  state <- studio_state()
  for (a in analysis_registry()) {
    shiny::testServer(mod_wizard_server, args = list(analysis = a, state = state), {
      expect_equal(analysis@id, a@id)
    })
  }
})

test_that("router refuses analysis views until data is loaded", {
  shiny::testServer(studio_server, {
    session$setInputs(studio_nav = "hub")
    expect_equal(state$rv$view, "landing")
    state$set_data(datasets::iris, "iris")
    expect_equal(state$rv$view, "overview")
    session$setInputs(studio_nav = "wiz-anova")
    expect_equal(state$rv$view, "wiz-anova")
    session$setInputs(studio_nav = "not-a-view")
    expect_equal(state$rv$view, "wiz-anova")
  })
})

test_that("wizard walks variables -> options -> plots -> results", {
  state <- studio_state()
  state$set_data(datasets::ToothGrowth, "ToothGrowth")
  shiny::testServer(mod_wizard_server,
                    args = list(analysis = get_analysis("tests"), state = state), {
    session$setInputs(roles = list(x = list("len"), y = list("supp")), opt_test = "t2",
                      opt_alternative = "two.sided", opt_mu = 0, opt_conf = 0.95,
                      opt_var_equal = FALSE)
    expect_length(issues(), 0L)
    session$setInputs(step_go = "next"); expect_equal(step(), 2L)
    session$setInputs(step_go = "next"); expect_equal(step(), 3L)
    session$setInputs(step_go = "next"); expect_equal(step(), 4L)
    st <- run_state()
    expect_equal(st$status, "ok")
    expect_equal(st$result@payload$res$test$p.value, stats::t.test(len ~ supp, datasets::ToothGrowth)$p.value)
    session$setInputs(step_go = "back"); expect_equal(step(), 3L)
  })
})

test_that("wizard blocks Next without required variables and surfaces run errors", {
  state <- studio_state()
  state$set_data(datasets::ToothGrowth, "ToothGrowth")
  shiny::testServer(mod_wizard_server,
                    args = list(analysis = get_analysis("tests"), state = state), {
    session$setInputs(roles = list(x = list(), y = list()))
    session$setInputs(step_go = "next")
    expect_equal(step(), 1L)
    # chi-square with a numeric variable fails inside the engine, not the app
    session$setInputs(roles = list(x = list("len"), y = list("supp")), opt_test = "chisq")
    session$setInputs(step_go = "next")
    session$setInputs(step_go = "next")
    session$setInputs(step_go = "next")
    expect_equal(step(), 4L)
    expect_equal(run_state()$status, "error")
    expect_match(run_state()$message, "categorical")
  })
})

test_that("overview toggles a column type and rejects impossible conversions", {
  state <- studio_state()
  state$set_data(data.frame(a = c(1, 2, 3), s = c("x", "y", "z")), "d")
  shiny::testServer(mod_data_overview_server, args = list(state = state), {
    session$setInputs(toggle_type = "a")
    expect_equal(detect_type(state$data()$a), "categorical")
    session$setInputs(toggle_type = "s")
    expect_equal(detect_type(state$data()$s), "categorical")
  })
})
