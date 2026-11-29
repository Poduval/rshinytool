# Data preparation steps: each step against direct R, problems, save/load,
# and the exported script run for real (it must rebuild the app's data).

prep_data <- function() {
  tg <- datasets::ToothGrowth
  n <- nrow(tg)
  d <- data.frame(
    len = tg$len, supp = tg$supp, dose = tg$dose,
    other = round(tg$len * 0.8 + (seq_len(n) %% 7), 2),
    grp3 = rep(c("a", "b", "c"), length.out = n),
    flag = rep(c("u", "v"), each = n / 2),
    stringsAsFactors = FALSE)
  d$len[c(3, 40)] <- NA
  d$other[c(5, 41)] <- NA
  d
}

run_script <- function(project) {
  text <- build_script(project)
  env <- new.env(parent = globalenv())
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  utils::capture.output(eval(parse(text = text, keep.source = FALSE), env))
  list(env = env, text = text)
}

prep_project <- function(steps = list(), data = prep_data(), overrides = character()) {
  p <- Project(data, "Prep test", "prep data", overrides = overrides)
  p <- project_add_chapter(p, "Main")
  for (s in steps) p <- project_add_step(p, s)
  p
}

test_that("each step matches a direct R calculation", {
  d <- prep_data()
  p <- prep_project(list(
    prep_compute("sum2", "len", "+", "other", TRUE),
    prep_compute("per", "len", "/", 0, FALSE),
    prep_transform("loglen", "len", "log"),
    prep_transform("z", "other", "zscore"),
    prep_transform("r1", "other", "round", 0),
    prep_bin("lb", "len", "breaks", breaks = c(10, 20)),
    prep_bin("qb", "other", "quantile", 4),
    prep_merge("g2", "grp3", c("a", "b"), "ab")))
  out <- project_data(p)
  expect_equal(out$sum2, d$len + d$other)
  expect_true(all(is.na(out$per)))                      # division by 0 -> NA, not Inf
  expect_equal(out$loglen, log(d$len))
  expect_equal(out$z, as.numeric(scale(d$other)))
  expect_equal(out$r1, round(d$other))
  expect_equal(as.character(out$lb[1]), as.character(cut(d$len, c(-Inf, 10, 20, Inf), include.lowest = TRUE, dig.lab = 4)[1]))
  expect_equal(nlevels(out$qb), 4L)
  expect_equal(levels(out$g2), c("ab", "c"))
  expect_equal(as.character(out$g2[1:3]), c("ab", "ab", "c"))
  expect_length(project_prepared(p)$problems, 0L)
})

test_that("a filter step applies to every chapter, chapter filters narrow further", {
  p <- prep_project(list(prep_filter(Filter(list(FilterCondition("supp", "==", "VC"))))))
  expect_true(all(project_data(p)$supp == "VC"))
  p <- project_set_chapter(p, "c1", filter = Filter(list(FilterCondition("len", ">", 20))))
  cd <- chapter_data(p, p@chapters[[1]], project_data(p))
  expect_lt(cd$n_kept, nrow(project_data(p)))
  expect_equal(cd$n_total, nrow(project_data(p)))
})

test_that("bad steps are refused or skipped with a reason, never crash", {
  p <- prep_project()
  expect_match(prep_check_add(p, prep_compute("len", "len", "+", 1, FALSE)), "already exists")
  expect_match(prep_check_add(p, prep_compute("x", "supp", "+", 1, FALSE)), "must be numeric")
  expect_match(prep_check_add(p, prep_compute("", "len", "+", 1, FALSE)), "name")
  expect_match(prep_check_add(p, prep_bin("b", "len", "breaks", breaks = NA_real_)), "cut points")
  expect_match(prep_check_add(p, prep_merge("m", "grp3", character(), "x")), "Choose")
  expect_match(prep_check_add(p, prep_filter(Filter(list(FilterCondition("len", ">", 1000))))), "no rows")
  expect_length(prep_check_add(p, prep_transform("len", "len", "sqrt")), 0L)   # may replace itself

  # removing the step another depends on skips the later one and says so
  p <- prep_project(list(prep_transform("a", "len", "sqrt"), prep_compute("b", "a", "*", 2, FALSE)))
  p <- project_remove_step(p, 1L)
  expect_false("b" %in% names(project_data(p)))
  expect_match(project_prepared(p)$problems, "Step 1")
})

test_that("steps change the cache key and survive save and load", {
  p0 <- prep_project()
  steps <- list(prep_filter(Filter(list(FilterCondition("len", ">", 5)))),
                prep_compute("x2", "len", "*", 2, FALSE),
                prep_bin("bb", "len", "width", 3), prep_merge("g2", "grp3", c("a", "b"), "ab"))
  p <- prep_project(steps)
  it <- Item("analysis", "descriptives", roles = list(vars = "len"))
  k <- function(p) { p <- project_add_item(p, "c1", it); item_key(p, p@chapters[[1]], p@chapters[[1]]@items[[1]]) }
  expect_false(identical(k(p0), k(p)))

  f <- tempfile(fileext = ".ssproj")
  save_project(p, f)
  q <- load_project(f)
  expect_length(q@steps, 4L)
  expect_equal(project_data(q), project_data(p))
  expect_equal(vapply(q@steps, describe_step, ""), vapply(p@steps, describe_step, ""))
})

test_that("the exported script rebuilds the prepared data exactly", {
  p <- prep_project(list(
    prep_filter(Filter(list(FilterCondition("flag", "==", "u"), FilterCondition("len", ">", 3)))),
    prep_compute("sum2", "len", "+", "other", TRUE),
    prep_transform("lg", "len", "log10"),
    prep_transform("rk", "other", "rank"),
    prep_transform("rd", "other", "round", 1),
    prep_bin("w3", "len", "width", 3),
    prep_bin("q3", "other", "quantile", 3),
    prep_bin("cut2", "len", "breaks", breaks = c(15.5, 8)),
    prep_merge("g2", "grp3", c("a", "c"), "ac")),
    overrides = c(dose = "categorical"))
  r <- run_script(p)
  expect_equal(r$env$data, project_data(p))
  expect_match(r$text, "Data preparation")
  expect_no_match(r$text, "Step \\d+ skipped")
})

test_that("a skipped step is commented in the script, and the script still runs", {
  p <- prep_project(list(prep_transform("a", "len", "sqrt"), prep_compute("b", "a", "*", 2, FALSE)))
  p <- project_remove_step(p, 1L)
  r <- run_script(p)
  expect_match(r$text, "Step 1 skipped")
  expect_equal(r$env$data, project_data(p))
})

test_that("a type set by hand on a created column is kept in the script", {
  p <- prep_project(list(prep_bin("w3", "len", "width", 3)), overrides = c(w3 = "categorical"))
  r <- run_script(p)
  expect_equal(r$env$data, project_data(p))
})

test_that("analyses and the report use the prepared data", {
  p <- prep_project(list(prep_compute("len2", "len", "*", 2, FALSE)))
  it <- Item("analysis", "descriptives", roles = list(vars = "len2"), opts = list(stats = "mean"))
  p <- project_add_item(p, "c1", it)
  res <- resolve_item(p, "c1", p@chapters[[1]]@items[[1]]@id)
  expect_equal(res$status, "ok")
  expect_match(build_report(p), "len2 = len × 2")
})

test_that("state: adding a step rebuilds the data and resets the wizards", {
  state <- studio_state()
  state$set_data(datasets::ToothGrowth, "ToothGrowth")
  before <- shiny::isolate(state$rv$reset)
  state$update_prep(function(p) project_add_step(p, prep_compute("len2", "len", "*", 2, FALSE)))
  expect_true("len2" %in% names(shiny::isolate(state$rv$data)))
  expect_equal(shiny::isolate(state$rv$reset), before + 1L)
})

test_that("the prep module adds and removes steps", {
  state <- studio_state()
  state$set_data(datasets::ToothGrowth, "ToothGrowth")
  shiny::testServer(mod_data_prep_server, args = list(state = state), {
    session$setInputs(kind = "compute", c_left = "len", c_op = "*", c_right_kind = "value",
                      c_value = 3, out = "")
    session$setInputs(add = 1)
    expect_equal(names(state$rv$project@steps[[1]]@params)[1], "left")
    expect_true("len_times_3" %in% names(state$rv$data))
    session$setInputs(kind = "bin", b_col = "len", b_method = "breaks", b_n = 3, b_breaks = "10, 20",
                      out = "lenband", add = 2)
    expect_true("lenband" %in% names(state$rv$data))
    session$setInputs(step_remove = 1)
    expect_false("len_times_3" %in% names(state$rv$data))
    session$setInputs(kind = "filter", f_col = "supp", f_op = "==", f_val = "VC", add = 3)
    expect_true(all(state$rv$data$supp == "VC"))
  })
})

test_that("parse_numbers reads comma, semicolon and space lists", {
  expect_equal(parse_numbers("18, 30;65 70"), c(18, 30, 65, 70))
  expect_true(anyNA(parse_numbers("18, abc")))
  expect_length(parse_numbers(""), 0L)
})

test_that("a column filter keeps or drops columns, refuses bad input, and exports", {
  keep <- prep_columns(c("len", "supp"), "keep")
  drop <- prep_columns(c("other", "flag"), "drop")
  p <- prep_project(list(keep))
  expect_equal(names(project_data(p)), c("len", "supp"))
  expect_equal(names(project_data(prep_project(list(drop)))), c("len", "supp", "dose", "grp3"))
  expect_match(prep_check_add(prep_project(), prep_columns(character())), "at least one")
  expect_match(prep_check_add(prep_project(), prep_columns("nope")), "not in the data")
  expect_match(prep_check_add(prep_project(), prep_columns(names(prep_data()), "drop")), "no columns")
  # a later step on a dropped column is skipped with a reason
  p2 <- prep_project(list(prep_columns("len", "drop"), prep_transform("l", "len", "sqrt")))
  expect_match(project_prepared(p2)$problems, "Step 2")
  # script rebuilds the data
  p3 <- prep_project(list(keep, drop = prep_columns("supp", "drop")))
  expect_equal(run_script(p3)$env$data, project_data(p3))
  expect_equal(describe_step(keep), "Keep only the columns len, supp")
})
