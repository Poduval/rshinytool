# The exported script is run for real and its numbers are compared with the
# app's engines, so the two can never silently disagree.

script_data <- function() {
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
  d$grp3[7] <- NA
  d
}

run_script <- function(project, cache = NULL) {
  text <- build_script(project, cache)
  env <- new.env(parent = globalenv())
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  # ties make wilcox.test warn, as it should when a user runs the script
  suppressWarnings(utils::capture.output(eval(parse(text = text, keep.source = FALSE), env)))
  list(env = env, text = text)
}

item <- function(analysis, roles, opts = list()) Item("analysis", analysis, roles = roles, opts = opts)

# Project with one item per case, in a chapter with the given filter.
project_with <- function(items, filter = Filter(), data = script_data(), overrides = character()) {
  p <- Project(data, "Script test", "script data", overrides = overrides)
  p <- project_add_chapter(p, "Main", filter)
  cid <- p@chapters[[1]]@id
  for (it in items) p <- project_add_item(p, cid, it)
  p
}

engine <- function(p, i) {      # the app's result for item i of the first chapter
  ch <- p@chapters[[1]]
  resolve_item(p, ch@id, ch@items[[i]]@id)$result
}

test_that("the script rebuilds the typed data and the chapter subset exactly", {
  flt <- Filter(list(FilterCondition("supp", "==", "VC"), FilterCondition("len", ">", 10)))
  p <- project_with(list(item("descriptives", list(vars = "len"), list(stats = "mean"))), flt,
                    overrides = c(dose = "categorical"))
  r <- run_script(p)
  expect_equal(r$env$data, project_data(p))
  cd <- chapter_data(p, p@chapters[[1]])$data
  expect_equal(r$env$chapter_1, cd)
  expect_equal(levels(r$env$chapter_1$supp), "VC")   # unused levels dropped, as in the app
})

test_that("every filter operator selects the same rows as the app", {
  d <- script_data()
  ops <- list(
    FilterCondition("supp", "==", "VC"), FilterCondition("supp", "!=", "VC"),
    FilterCondition("grp3", "in", c("a", "b")), FilterCondition("grp3", "not_in", "a"),
    FilterCondition("len", "<", 15), FilterCondition("len", "<=", 15),
    FilterCondition("len", ">", 15), FilterCondition("len", ">=", 15),
    FilterCondition("len", "==", 4.2), FilterCondition("len", "!=", 4.2),
    FilterCondition("len", "is_na"), FilterCondition("grp3", "not_na"))
  for (op in ops) for (combine in c("and", "or")) {
    f <- Filter(list(op, FilterCondition("other", ">", 5)), combine)
    p <- project_with(list(item("descriptives", list(vars = "other"), list(stats = "n"))), f, d)
    cd <- chapter_data(p, p@chapters[[1]])
    info <- describe_filter(f)
    if (cd$n_kept > 0L) {
      expect_equal(run_script(p)$env$chapter_1, cd$data, info = info)
    } else {
      expect_match(build_script(p), "its filter leaves no rows", fixed = TRUE, info = info)
    }
  }
})

test_that("hypothesis tests in the script give the app's numbers", {
  cases <- list(
    list(list(x = "len"), list(test = "t1", mu = 15, alternative = "greater", conf = 0.9)),
    list(list(x = "len", y = "supp"), list(test = "t2", var_equal = FALSE)),
    list(list(x = "len", y = "supp"), list(test = "t2", var_equal = TRUE, alternative = "less")),
    list(list(x = "len", y = "supp"), list(test = "wilcox")),
    list(list(x = "len", y = "supp"), list(test = "var", conf = 0.99)),
    list(list(x = "len", y = "other"), list(test = "tpair")),
    list(list(x = "len", y = "other"), list(test = "wilcox")),     # paired (numeric y)
    list(list(x = "len"), list(test = "wilcox", mu = 18)),          # one-sample
    list(list(x = "len"), list(test = "shapiro")),
    list(list(x = "supp", y = "flag"), list(test = "chisq")))
  items <- lapply(cases, function(cs) item("tests", cs[[1]], cs[[2]]))
  p <- project_with(items)
  r <- run_script(p)
  for (i in seq_along(cases)) {
    ref <- engine(p, i)@payload$res$test
    got <- r$env[[paste0("r", i)]]
    info <- paste(cases[[i]][[2]], collapse = " ")
    expect_equal(got$p.value, ref$p.value, info = info)
    expect_equal(unname(got$statistic), unname(ref$statistic), info = info)
    expect_equal(got$method, ref$method, info = info)
  }
})

test_that("ANOVA in the script matches the app, with and without interaction and post-hoc", {
  d <- script_data()
  d$dose <- factor(d$dose)
  cases <- list(
    list(list(response = "len", factors = "dose"), list(alpha = 0.01)),
    list(list(response = "len", factors = c("supp", "dose")), list(interaction = TRUE, posthoc = FALSE)),
    list(list(response = "len", factors = c("supp", "grp3")), list(interaction = FALSE, alpha = 0.1)))
  p <- project_with(lapply(cases, function(cs) item("anova", cs[[1]], cs[[2]])), data = d)
  r <- run_script(p)
  for (i in seq_along(cases)) {
    ref <- engine(p, i)@payload$res
    got <- r$env[[paste0("r", i)]]
    expect_equal(coef(got), coef(ref$fit), info = i)
    expect_equal(summary(got)[[1]][["Pr(>F)"]], summary(ref$fit)[[1]][["Pr(>F)"]], info = i)
    if (!is.null(ref$tukey)) {
      expect_equal(unname(r$env[[paste0("r", i, "_tukey")]][[1]][, "p adj"]),
                   unname(TukeyHSD(ref$fit, conf.level = 1 - ref$alpha)[[1]][, "p adj"]), info = i)
    }
  }
  expect_false(exists("r2_tukey", r$env))   # post-hoc was switched off for item 2
})

test_that("Kruskal-Wallis, Fisher, McNemar and multi-variable tests in the script match the app", {
  d <- script_data()
  d$flag2 <- rep(c("u", "v", "v", "u"), length.out = nrow(d))
  cases <- list(
    list(list(x = "len", y = "grp3"), list(test = "kruskal", adjust = "bonferroni")),
    list(list(x = "supp", y = "flag"), list(test = "fisher", alternative = "two.sided", conf = 0.9)),
    list(list(x = "flag", y = "flag2"), list(test = "mcnemar")))
  multi <- list(
    list(list(x = c("len", "other"), y = "supp"), list(test = "t2", adjust = "holm")),
    list(list(x = c("len", "other"), y = "grp3"), list(test = "kruskal", adjust = "BH")),
    list(list(x = c("len", "other"), y = "supp"), list(test = "wilcox", adjust = "bonferroni")),
    list(list(x = c("len", "other")), list(test = "t1", mu = 10, adjust = "none")),
    list(list(x = c("len", "other")), list(test = "shapiro", adjust = "hochberg")),
    list(list(x = c("supp", "flag"), y = "flag2"), list(test = "chisq", adjust = "holm")))
  p <- project_with(lapply(c(cases, multi), function(cs) item("tests", cs[[1]], cs[[2]])), data = d)
  r <- run_script(p)
  for (i in seq_along(cases)) {
    ref <- engine(p, i)@payload$res$test
    got <- r$env[[paste0("r", i)]]
    expect_equal(got$p.value, ref$p.value, info = i)
    expect_equal(got$method, ref$method, info = i)
  }
  for (j in seq_along(multi)) {
    i <- length(cases) + j
    ref <- engine(p, i)@payload$res
    got <- r$env[[paste0("r", i)]]
    expect_equal(got[["p-value"]], unname(ref$pvals), info = j)
    expect_equal(got[["Adjusted p"]], unname(ref$adjusted), info = j)
    expect_equal(got$Variable, ref$x, info = j)
  }
  expect_equal(r$env$r4[["Adjusted p"]], p.adjust(r$env$r4[["p-value"]], "holm"))
})

test_that("ANOVA pairwise post-hoc in the script matches the app", {
  d <- script_data()
  d$dose <- factor(d$dose)
  cases <- list(
    list(list(response = "len", factors = "dose"), list(posthoc_method = "t", adjust = "bonferroni")),
    list(list(response = "len", factors = c("supp", "grp3")), list(posthoc_method = "wilcox", adjust = "BH")))
  p <- project_with(lapply(cases, function(cs) item("anova", cs[[1]], cs[[2]])), data = d)
  r <- run_script(p)
  for (i in seq_along(cases)) {
    ref <- engine(p, i)@payload$res
    got <- r$env[[paste0("r", i, "_pairwise")]]
    expect_false(exists(paste0("r", i, "_tukey"), r$env))
    for (f in ref$factors) {
      m <- got[[f]]$p.value
      expect_equal(m[!is.na(m)], ref$pairwise$`p adj`[ref$pairwise$Term == f], info = paste(i, f))
    }
  }
})

test_that("correlation and regression in the script match the app", {
  d <- script_data()
  p <- project_with(list(
    item("regression", list(response = character(), predictors = c("len", "other", "dose")),
         list(method = "spearman", conf = 0.9)),
    item("regression", list(response = character(), predictors = c("len", "other")),
         list(method = "pearson")),
    item("regression", list(response = "len", predictors = c("other", "supp", "dose")), list(conf = 0.9)),
    item("regression", list(response = "len", predictors = "other"), list(conf = 0.95))), data = d)
  r <- run_script(p)
  expect_equal(r$env$r1, engine(p, 1)@payload$res$matrix)
  expect_equal(r$env$r2, engine(p, 2)@payload$res$matrix)
  tab <- engine(p, 2)@payload$res$table
  expect_equal(round(r$env$r2_tests$estimate, 4), tab$r)
  expect_equal(r$env$r2_tests[["CI lower"]] |> round(4), tab[["CI lower"]])
  expect_true(all(is.na(r$env$r1_tests[["CI lower"]])))     # no CI for Spearman
  for (i in 3:4) {
    ref <- engine(p, i)@payload$res
    expect_equal(coef(r$env[[paste0("r", i)]]), coef(ref$fit), info = i)
    expect_equal(summary(r$env[[paste0("r", i)]])$r.squared, ref$r2, info = i)
  }
})

test_that("clustering in the script reproduces the app's clusters and elbow curve", {
  p <- project_with(list(
    item("clustering", list(vars = c("len", "other")), list(k = 3, nstart = 10, seed = 42, standardize = TRUE)),
    item("clustering", list(vars = c("len", "other", "dose")), list(k = 2, nstart = 5, seed = 7, standardize = FALSE))))
  r <- run_script(p)
  for (i in 1:2) {
    ref <- engine(p, i)@payload$res
    expect_equal(r$env[[paste0("r", i)]]$cluster, ref$fit$cluster, info = i)
    expect_equal(r$env[[paste0("r", i, "_elbow")]], ref$elbow$tot_withinss, info = i)
  }
})

test_that("descriptives in the script match the app's tables", {
  p <- project_with(list(
    item("descriptives", list(vars = c("len", "other", "grp3"), group = character()),
         list(stats = c("n", "missing", "mean", "sd", "se", "min", "q1", "median", "q3", "max"), digits = 3)),
    item("descriptives", list(vars = c("len", "grp3"), group = "supp"), list(stats = c("mean", "sd"), digits = 1))))
  r <- run_script(p)
  for (i in 1:2) {
    ref <- engine(p, i)
    expect_equal(as.data.frame(r$env[[paste0("r", i)]]$numeric), as.data.frame(ref@tables[["Numeric summary"]]),
                 ignore_attr = "row.names", info = i)
  }
  freq <- engine(p, 1)@tables[["Frequencies: grp3"]]
  expect_equal(as.integer(r$env$r1$frequencies$grp3[, "Count"]), freq$Count)
  expect_equal(unname(r$env$r1$frequencies$grp3[, "Percent"]), freq$Percent)
})

test_that("user text can never become code", {
  evil <- "x\nassign('pwned', TRUE)\n# "
  p <- Project(script_data(), paste0("Proj", evil), paste0("data", evil))
  p <- project_add_chapter(p, evil)
  cid <- p@chapters[[1]]@id
  p <- project_add_item(p, cid, Item("note", text = evil))
  p <- project_add_item(p, cid, Item("analysis", "descriptives", title = evil,
                                     roles = list(vars = "len"), opts = list(stats = "mean")))
  r <- run_script(p)
  expect_false(exists("pwned", r$env))
  # values and column names with quotes, backticks and raw-string closers are only ever literals
  d <- data.frame(a = c("say \"hi\"", ")-\"", "it's `x`"), `weird col` = c(1, 2, 3),
                  check.names = FALSE, stringsAsFactors = FALSE)
  q <- Project(d, "q")
  q <- project_add_chapter(q, "c", Filter(list(FilterCondition("a", "==", "say \"hi\""))))
  q <- project_add_item(q, q@chapters[[1]]@id, Item("analysis", "descriptives",
        roles = list(vars = "weird col"), opts = list(stats = "n")))
  rq <- run_script(q)
  expect_equal(as.character(rq$env$data$a), d$a)
  expect_equal(nrow(rq$env$chapter_1), 1L)
  expect_equal(rq$env$r1$numeric$N, 1)
})

test_that("items that cannot run, missing generators and bad chapters are comments, not broken code", {
  p <- project_with(list(
    item("tests", list(x = "no_such_column")),
    Item("note", text = "keep in mind"),
    item("anova", list(response = "len", factors = "supp"))))
  p <- project_add_chapter(p, "Broken", Filter(list(FilterCondition("zzz", "==", 1))))
  p <- project_add_chapter(p, "Empty", Filter(list(FilterCondition("len", ">", 1000))))
  text <- build_script(p)
  expect_match(text, "Not included, it could not be computed", fixed = TRUE)
  expect_match(text, "# Note: keep in mind", fixed = TRUE)
  expect_match(text, "This chapter is skipped: Filter variable not in the data: zzz.", fixed = TRUE)
  expect_match(text, "its filter leaves no rows", fixed = TRUE)
  expect_no_error(parse(text = text))

  # an analysis without a generator still lets the script be written
  noscript <- Analysis("noscript", "No script", "d", roles = list(RoleSpec("x")),
                       run = function(data, roles, opts) AnalysisResult(summary = "ok"))
  local_mocked_bindings(get_analysis = function(id) if (id == "noscript") noscript else NULL, .package = "statstudio")
  q <- Project(script_data(), "q")
  q <- project_add_chapter(q, "c")
  q <- project_add_item(q, q@chapters[[1]]@id, Item("analysis", "noscript", roles = list(x = "len")))
  expect_match(build_script(q), "R script is not available for this analysis yet", fixed = TRUE)
})

test_that("large data is read from a CSV that the app can export", {
  big <- data.frame(x = seq_len(300), g = rep(c("a", "b"), 150))
  p <- Project(big, "Big", "My big data")
  p <- project_add_chapter(p, "c")
  p <- project_add_item(p, p@chapters[[1]]@id, Item("analysis", "descriptives",
        roles = list(vars = "x"), opts = list(stats = "mean")))
  small_limit <- script_data_lines(p, embed_limit = 100L)
  expect_match(paste(small_limit, collapse = "\n"), "my-big-data.csv", fixed = TRUE)
  expect_no_match(paste(small_limit, collapse = "\n"), "0,\"a\"|299,", perl = TRUE)

  dir <- tempfile(); dir.create(dir)
  write_data_csv(p, file.path(dir, script_data_file(p)))
  writeLines(build_script(p), file.path(dir, "s.R"))
  # force the file branch by lowering the embedding limit for this run
  text <- paste(c(small_limit, script_type_lines(p@data, project_data(p))), collapse = "\n")
  env <- new.env(); withr_dir <- setwd(dir); on.exit(setwd(withr_dir), add = TRUE)
  eval(parse(text = text), env)
  expect_equal(env$data, project_data(p))
})

test_that("write_script and the header describe the project", {
  p <- project_with(list(item("descriptives", list(vars = "len"), list(stats = "mean"))))
  f <- tempfile(fileext = ".R")
  write_script(p, f)
  text <- paste(readLines(f, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  expect_match(text, "Analysis script for the STATS Studio project: Script test", fixed = TRUE)
  expect_match(text, "Uses base R only", fixed = TRUE)
  expect_match(text, "# End of script", fixed = TRUE)
  expect_no_match(text, "statstudio", fixed = TRUE)     # no dependency on this package
  expect_no_match(text, ":::", fixed = TRUE)
})

test_that("the Export menu offers report and data downloads and a View R code action", {
  shiny::testServer(studio_server, {
    expect_null(output$project_ctl)                       # nothing before a project exists
    state$set_data(datasets::ToothGrowth, "ToothGrowth")
    state$update(function(p) project_add_item(p, state$rv$active, Item("analysis", "descriptives",
      roles = list(vars = "len"), opts = list(stats = "mean", digits = 2))))
    session$flushReact()
    html <- paste(output$project_ctl$html, collapse = "")
    for (label in c("Report (HTML)", "View R code", "Data (CSV)", "Save project")) {
      expect_match(html, label, fixed = TRUE)
    }
    expect_no_match(html, "export_script", fixed = TRUE)   # the R code is viewed, not downloaded
    expect_match(build_script(state$project(), cache = state$cache),
                 "r1 <- list(numeric = r1_numeric)", fixed = TRUE)
    csv <- utils::read.csv(output$export_data)
    expect_equal(dim(csv), dim(datasets::ToothGrowth))
    expect_match(paste(readLines(output$export_report, warn = FALSE, encoding = "UTF-8"), collapse = "\n"),
                 "Statistical methods", fixed = TRUE)
  })
})

test_that("visualisation scripts run and reproduce the plotted data", {
  d <- script_data()
  cases <- list(
    list(list(x = "other", y = "len", group = "supp"), list(type = "scatter")),
    list(list(x = "other", y = "len"), list(type = "line")),
    list(list(x = "supp", y = "len"), list(type = "bar", stat = "median")),
    list(list(x = "grp3", group = "supp"), list(type = "bar")),
    list(list(x = "grp3"), list(type = "pie")),
    list(list(x = "len", y = "grp3"), list(type = "box")),
    list(list(x = "len"), list(type = "box")))
  for (cs in cases) {
    r <- run_script(project_with(list(item("visualisation", cs[[1]], cs[[2]])), data = d))
    got <- r$env$r1
    res <- engine(project_with(list(item("visualisation", cs[[1]], cs[[2]])), data = d), 1)@payload$res
    if (res$type %in% c("bar", "pie")) {
      expect_equal(as.numeric(got), as.numeric(res$table), info = res$type)
    } else {
      expect_equal(nrow(got), res$n, info = res$type)
    }
  }
})
