# ==== Hypothesis tests: module spec ====

analysis_tests <- function() {
  Analysis(
    id = "tests",
    title = "Hypothesis tests",
    description = "t-tests, Wilcoxon, F-test, Shapiro-Wilk and chi-square, with plots and plain-language conclusions.",
    icon = "flask",
    roles = list(
      RoleSpec("x", "Variable", "any",
               hint = "The numeric outcome (or first categorical variable for chi-square)"),
      RoleSpec("y", "Second variable / groups", "any", required = FALSE,
               hint = "Groups (2 levels) for two-sample tests, the second measure for paired tests")
    ),
    options_ui = function(opt) {
      tagList(
        selectInput(opt("test"), "Test", choices = test_choices),
        radioButtons(opt("alternative"), "Alternative hypothesis",
                     choices = c("Two-sided" = "two.sided", "Less" = "less", "Greater" = "greater"),
                     inline = TRUE),
        numericInput(opt("mu"), "Hypothesised value (one-sample tests)", 0, step = 0.1),
        sliderInput(opt("conf"), "Confidence level", 0.80, 0.99, 0.95, step = 0.01),
        checkboxInput(opt("var_equal"), "Assume equal variances (Student t-test)", FALSE)
      )
    },
    plot_options_ui = function(popt) {
      tags$p(class = "muted", "Plots update with the results. No extra options for this test.")
    },
    run = run_tests
  )
}

run_tests <- function(data, roles, opts) {
  conf <- opt_num(opts, "conf", 0.95)
  res <- calc_test(
    data, x = role_vars(roles, "x"), y = role_vars(roles, "y"),
    test = opt_chr(opts, "test", "t1"), alternative = opt_chr(opts, "alternative", "two.sided"),
    mu = opt_num(opts, "mu", 0), conf_level = conf, var_equal = opt_flag(opts, "var_equal")
  )
  tables <- c(list("Test result" = res$table), res$extra)
  notes <- character()
  if (isTRUE(res$small_expected)) {
    notes <- "Some expected counts are below 5; the chi-square approximation may be unreliable."
  }
  plots <- list("Main plot" = plot_test_main)
  if (!is.null(res$xv) || !is.null(res$diff)) plots[["Normal Q-Q"]] <- plot_test_qq
  what <- switch(res$kind,
    t1 = "a difference from the hypothesised mean", wilcox1 = "a difference from the hypothesised location",
    t2 = "a difference between the group means", wilcox = "a difference between the groups",
    tpair = "a difference between the paired measurements",
    wilcox_paired = "a difference between the paired measurements",
    var = "unequal variances", shapiro = "non-normality", chisq = "an association",
    "an effect")
  AnalysisResult(tables = tables, plots = plots, notes = notes,
                 summary = interpret_p(res$test$p.value, 1 - conf, what),
                 payload = list(res = res))
}
