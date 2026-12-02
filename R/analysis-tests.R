# ==== Hypothesis tests: module spec ====

analysis_tests <- function() {
  Analysis(
    id = "tests",
    title = "Hypothesis tests",
    description = "t-tests, Wilcoxon, Kruskal-Wallis, F-test, Shapiro-Wilk, chi-square, Fisher and McNemar, with multiple-testing adjustment across many variables.",
    icon = "flask",
    roles = list(
      RoleSpec("x", "Variable", "any", multiple = TRUE,
               hint = "The numeric outcome (or first categorical variable for chi-square). Add several to run the test for each, with adjusted p-values"),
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
        checkboxInput(opt("var_equal"), "Assume equal variances (Student t-test)", FALSE),
        selectInput(opt("adjust"), "p-value adjustment (several variables, Kruskal-Wallis pairs)",
                    choices = adjust_choices)
      )
    },
    plot_options_ui = function(popt) {
      tags$p(class = "muted", "Plots update with the results. No extra options for this test.")
    },
    run = run_tests,
    script = script_tests,
    info = info_tests(),
    method_help = method_help_tests
  )
}

run_tests <- function(data, roles, opts) {
  conf <- opt_num(opts, "conf", 0.95)
  xs <- role_vars(roles, "x")
  adjust <- adjust_method(opt_chr(opts, "adjust", "holm"))
  args <- list(data, y = role_vars(roles, "y"),
               test = opt_chr(opts, "test", "t1"), alternative = opt_chr(opts, "alternative", "two.sided"),
               mu = opt_num(opts, "mu", 0), conf_level = conf, var_equal = opt_flag(opts, "var_equal"),
               adjust = adjust)
  if (length(xs) > 1L) return(run_tests_multi(xs, args, conf, adjust))
  res <- do.call(calc_test, c(args[1], list(x = xs), args[-1]))
  tables <- c(list("Test result" = res$table), res$extra)
  notes <- character()
  if (isTRUE(res$small_expected)) {
    notes <- "Some expected counts are below 5; the chi-square approximation may be unreliable."
  }
  if (!is.null(res$pairwise)) {
    notes <- c(notes, sprintf(
      "Pairwise p-values use %s adjustment, which controls %s.", adjust_label(adjust), adjust_controls(adjust)))
  }
  plots <- list("Main plot" = plot_test_main)
  if (!is.null(res$xv) || !is.null(res$diff)) plots[["Normal Q-Q"]] <- plot_test_qq
  what <- switch(res$kind,
    t1 = "a difference from the hypothesised mean", wilcox1 = "a difference from the hypothesised location",
    t2 = "a difference between the group means", wilcox = "a difference between the groups",
    kruskal = "a difference between the groups",
    tpair = "a difference between the paired measurements",
    wilcox_paired = "a difference between the paired measurements",
    mcnemar = "a change between the paired categories",
    var = "unequal variances", shapiro = "non-normality", chisq = , fisher = "an association",
    "an effect")
  AnalysisResult(tables = tables, plots = plots, notes = notes,
                 summary = interpret_p(res$test$p.value, 1 - conf, what),
                 payload = list(res = res), methods = methods_test(res, conf),
                 pvalues = stats::setNames(res$test$p.value, test_label(res)))
}

# What a single test tests, for the chapter-level p-value list.
test_label <- function(res) {
  sprintf("%s: %s", trimws(res$test$method),
          paste(c(res$x, if (length(res$y)) paste("by", res$y)), collapse = " "))
}

# One test run for several first variables, with adjusted p-values.
run_tests_multi <- function(xs, args, conf, adjust) {
  res <- do.call(calc_test_multi, c(args[1], list(xs = xs), args[-1]))
  tables <- list("Adjusted p-values" = res$table)
  tables[["Test used"]] <- data.frame(Test = res$method, Variables = length(res$x),
                                      Adjustment = adjust_label(adjust), check.names = FALSE)
  notes <- sprintf("%s adjustment controls %s across the %d tests; compare the adjusted p-values with %s.",
                   adjust_label(adjust), adjust_controls(adjust), length(res$x), res$alpha)
  if (adjust == "none") {
    notes <- c(notes, "p-values are unadjusted: with many tests, some will look significant by chance.")
  }
  if (length(res$failed)) {
    notes <- c(notes, sprintf("Skipped (test not possible): %s.",
                              paste(sprintf("%s (%s)", names(res$failed), res$failed), collapse = "; ")))
  }
  n_sig <- sum(res$adjusted < res$alpha)
  summary <- sprintf(
    "%d of %d tests are significant at alpha = %s after %s adjustment (%d before adjustment).",
    n_sig, length(res$x), res$alpha, adjust_label(adjust), sum(res$pvals < res$alpha))
  AnalysisResult(tables = tables, plots = list("Adjusted p-values" = plot_test_main),
                 notes = notes, summary = summary, payload = list(res = res),
                 methods = methods_test_multi(res, conf),
                 pvalues = stats::setNames(res$pvals, sprintf("%s: %s%s", trimws(res$method), res$x,
                                          if (length(res$y)) paste(" by", res$y) else "")))
}

methods_test <- function(res, conf) {
  ht <- res$test
  kind <- res$kind
  x <- res$x
  y <- res$y
  alt <- methods_alt(ht$alternative %||% "two.sided")
  welch <- grepl("Welch", ht$method, fixed = TRUE)
  impl <- sprintf("The implementation used was R's \"%s\".", trimws(ht$method))
  n <- switch(kind,
    t1 = , wilcox1 = , shapiro = sum(!is.na(res$xv)),
    tpair = , wilcox_paired = length(res$diff),
    t2 = , wilcox = , var = , kruskal = nrow(res$d),
    chisq = , fisher = , mcnemar = sum(res$tab))
  what <- switch(kind,
    t1 = sprintf("A one-sample t-test compared the mean of %s with the hypothesised value %s (%s test).",
                 x, fmt_num(res$mu), alt),
    t2 = sprintf("%s compared the mean of %s between the two groups of %s (%s test).",
                 if (welch) "Welch's two-sample t-test (not assuming equal variances)"
                 else "Student's two-sample t-test (assuming equal variances)", x, y, alt),
    tpair = sprintf("A paired-samples t-test compared the means of %s and %s (%s test).", x, y, alt),
    wilcox = sprintf("A Wilcoxon rank-sum (Mann-Whitney) test compared %s between the two groups of %s (%s test). %s",
                     x, y, alt, impl),
    wilcox1 = sprintf("A Wilcoxon signed-rank test compared the location of %s with %s (%s test). %s",
                      x, fmt_num(res$mu), alt, impl),
    wilcox_paired = sprintf("A Wilcoxon signed-rank test for paired samples compared %s and %s (%s test). %s",
                            x, y, alt, impl),
    var = sprintf("An F test compared the variances of %s between the two groups of %s (%s test).", x, y, alt),
    kruskal = sprintf("A Kruskal-Wallis rank-sum test compared %s across the %d groups of %s. %s",
                      x, nlevels(res$d$g), y, impl),
    fisher = sprintf("Fisher's exact test assessed the association between %s and %s (%s test).", x, y, alt),
    mcnemar = sprintf("McNemar's test assessed whether the paired categories %s and %s change between the two measurements. %s",
                      x, y, impl),
    shapiro = sprintf("The Shapiro-Wilk test assessed whether %s is normally distributed.", x),
    chisq = sprintf("A chi-square test of independence assessed the association between %s and %s. %s",
                    x, y, impl),
    sprintf("A hypothesis test was run on %s.", x))
  ci <- if (is.null(ht$conf.int)) character() else
    sprintf("Results are reported with %s.", methods_conf(conf))
  post <- if (!is.null(res$pairwise)) sprintf(
    "Post-hoc pairwise Wilcoxon rank-sum tests used %s p-value adjustment, which controls %s.",
    adjust_label(res$adjust), adjust_controls(res$adjust))
  c(what,
    sprintf("The analysis used %s complete %s.", format(n, big.mark = ","),
            if (kind %in% c("tpair", "wilcox_paired")) "pairs" else if (kind %in% table_tests) "cases" else "observations"),
    ci, post, methods_alpha(res$alpha))
}

methods_test_multi <- function(res, conf) {
  c(sprintf("The same test (%s) was run separately for each of %d variables (%s)%s.",
            trimws(res$method), length(res$x), methods_and(res$x),
            if (length(res$y)) sprintf(", using %s as the second variable", res$y) else ""),
    sprintf("Because several tests were run, p-values were adjusted with the %s method, which controls %s; adjusted p-values are compared with the significance level.",
            adjust_label(res$adjust), adjust_controls(res$adjust)),
    if (length(res$failed)) sprintf("The test could not be computed for: %s.", methods_and(names(res$failed))),
    methods_alpha(res$alpha))
}
