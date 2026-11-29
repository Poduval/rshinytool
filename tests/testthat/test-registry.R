test_that("the registry satisfies the extension contract", {
  reg <- analysis_registry()
  ids <- vapply(reg, function(a) a@id, character(1))
  expect_gte(length(reg), 6L)
  expect_false(anyDuplicated(ids) > 0)
  expect_true(all(c("descriptives", "tests", "anova", "regression", "clustering", "visualisation") %in% ids))
  for (a in reg) {
    expect_true(S7::S7_inherits(a, Analysis), info = a@id)
    expect_match(a@id, "^[a-z][a-z0-9-]*$")
    expect_true(nzchar(a@title) && nzchar(a@description), info = a@id)
    expect_true(a@icon %in% names(.icon_paths), info = a@id)
    role_names <- vapply(a@roles, function(r) r@name, character(1))
    expect_false(anyDuplicated(role_names) > 0, info = a@id)
    expect_true(all(vapply(a@roles, S7::S7_inherits, logical(1), RoleSpec)))
    expect_named(formals(a@run), c("data", "roles", "opts"))
    # option UIs build and use the id builders they are given
    ui <- a@options_ui(function(n) paste0("opt_", n))
    expect_true(is.null(ui) || inherits(ui, c("shiny.tag", "shiny.tag.list")))
    pui <- a@plot_options_ui(function(n) paste0("popt_", n))
    expect_true(is.null(pui) || inherits(pui, c("shiny.tag", "shiny.tag.list")))
  }
  expect_null(get_analysis("does-not-exist"))
  expect_equal(get_analysis("anova")@id, "anova")
})

test_that("Analysis rejects bad ids and roles", {
  expect_error(Analysis(id = "Bad Id", title = "t", description = "d", roles = list(), run = identity),
               "kebab-case")
  expect_error(Analysis(id = "ok", title = "t", description = "d", roles = list("x"), run = identity),
               "RoleSpec")
})

test_that("every registered analysis can run on suitable sample data", {
  s <- sample_datasets()
  tg <- apply_types(s$ToothGrowth$data)
  cases <- list(
    descriptives = list(tg, list(vars = c("len", "supp"), group = "supp"), list(stats = "mean")),
    tests = list(tg, list(x = "len", y = "supp"), list(test = "t2")),
    anova = list(tg, list(response = "len", factors = "supp"), list()),
    regression = list(tg, list(response = "len", predictors = "dose"), list()),
    clustering = list(apply_types(s$iris$data), list(vars = c("Sepal.Length", "Petal.Length")), list(k = 3)),
    visualisation = list(tg, list(x = "dose", y = "len"), list(type = "scatter"))
  )
  for (a in analysis_registry()) {
    case <- cases[[a@id]]
    expect_false(is.null(case), info = paste("no smoke case for", a@id))
    expect_length(validate_roles(a, case[[2]], case[[1]]), 0L)
    res <- a@run(case[[1]], case[[2]], case[[3]])
    expect_true(S7::S7_inherits(res, AnalysisResult), info = a@id)
    expect_gt(length(res@methods), 0L)   # every analysis describes what it did
    code <- a@script(case[[1]], "dat", "r1", case[[2]], case[[3]])   # ... and can export R code
    expect_type(code, "character")
    expect_no_error(parse(text = code))
    expect_true(any(grepl("^r1 <-|^r1_", code)), info = a@id)
    expect_gt(length(res@tables), 0L)
    expect_gt(length(res@plots), 0L)
    expect_true(nzchar(res@summary))
  }
})

test_that("every analysis has info content and the wizard shows an info popup", {
  for (a in analysis_registry()) {
    info <- a@info
    expect_true(nzchar(info$about), info = a@id)
    expect_true(length(info$method) > 0 && length(info$assumptions) > 0, info = a@id)
    expect_true(length(info$references) > 0, info = a@id)
    for (r in info$references) {
      expect_true(nzchar(r$label), info = a@id)
      expect_match(r$url, "^https://", info = a@id)
    }
    html <- as.character(mod_wizard_ui(paste0("wiz_", a@id), a))
    expect_match(html, "data-info-open", fixed = TRUE, info = a@id)
    expect_match(html, "<dialog", fixed = TRUE, info = a@id)
  }
  no_info <- Analysis("x", "X", "x", roles = list(), run = function(data, roles, opts) NULL)
  expect_null(analysis_info_button(no_info, "i"))
  expect_null(analysis_info_dialog(no_info, "i"))
})
