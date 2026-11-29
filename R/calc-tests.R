# ==== Hypothesis tests engine (no Shiny) ====

test_choices <- c(
  "One-sample t-test" = "t1",
  "Two-sample t-test (compare 2 groups)" = "t2",
  "Paired t-test (two numeric measurements)" = "tpair",
  "Wilcoxon / Mann-Whitney (non-parametric)" = "wilcox",
  "Kruskal-Wallis (3+ groups, non-parametric)" = "kruskal",
  "F-test for equal variances (2 groups)" = "var",
  "Shapiro-Wilk normality test" = "shapiro",
  "Chi-square test of independence" = "chisq",
  "Fisher's exact test (small counts)" = "fisher",
  "McNemar test (paired categorical)" = "mcnemar"
)

# Tests that are run once per variable when several first variables are chosen.
multi_tests <- c("t1", "t2", "wilcox", "kruskal", "var", "shapiro", "chisq", "fisher", "mcnemar")

# Tests whose input is a two-way table of two categorical variables.
table_tests <- c("chisq", "fisher", "mcnemar")

two_groups <- function(g, name) {
  g <- droplevels(g)
  if (nlevels(g) != 2L) {
    stop(sprintf("\"%s\" must have exactly 2 groups, but has %d.", name, nlevels(g)),
         call. = FALSE)
  }
  g
}

need_numeric <- function(data, v, label) {
  if (!length(v) || detect_type(data[[v]]) != "numeric") {
    stop(sprintf("%s must be a numeric variable.", label), call. = FALSE)
  }
}

#' Run one hypothesis test.
#'
#' @param data Data frame.
#' @param x,y Variable names (`y` may be `NULL`).
#' @param test One of `test_choices`.
#' @param adjust `stats::p.adjust` method for the Kruskal-Wallis post-hoc pairs.
#' @return List: `test` (htest), `table`, `extra` (named list of tables),
#'   `kind`, plus the vectors needed for plotting.
#' @noRd
calc_test <- function(data, x, y = NULL, test = "t1", alternative = "two.sided",
                      mu = 0, conf_level = 0.95, var_equal = FALSE, adjust = "holm") {
  adjust <- adjust_method(adjust)
  y <- if (length(y)) y else NULL
  out <- list(kind = test, x = x, y = y, mu = mu, extra = list(), alpha = 1 - conf_level)

  if (test %in% table_tests) {
    if (is.null(y)) stop("Add a second variable for this test.", call. = FALSE)
    if (detect_type(data[[x]]) != "categorical" || detect_type(data[[y]]) != "categorical") {
      stop("This test needs two categorical variables.", call. = FALSE)
    }
    if (test == "mcnemar") {
      lv <- union(levels(droplevels(data[[x]])), levels(droplevels(data[[y]])))
      if (length(lv) < 2L) stop("McNemar's test needs at least 2 categories.", call. = FALSE)
      tab <- table(factor(data[[x]], levels = lv), factor(data[[y]], levels = lv))
    } else {
      tab <- table(droplevels(data[[x]]), droplevels(data[[y]]))
    }
    if (any(dim(tab) < 2L)) stop("Both variables need at least 2 categories.", call. = FALSE)
    ht <- switch(test,
      chisq = suppressWarnings(stats::chisq.test(tab)),
      mcnemar = stats::mcnemar.test(tab),
      fisher = tryCatch(
        stats::fisher.test(tab, alternative = alternative, conf.level = conf_level),
        error = function(e) stop(
          "Fisher's exact test could not be computed for a table this large; use the chi-square test or fewer categories.",
          call. = FALSE)))
    out$test <- ht
    out$tab <- tab
    obs <- as.data.frame.matrix(tab)
    out$extra[["Observed counts"]] <- cbind(Level = rownames(obs), obs, row.names = NULL)
    if (test == "chisq") {
      ex <- as.data.frame.matrix(round(ht$expected, 2))
      out$extra[["Expected counts"]] <- cbind(Level = rownames(ex), ex, row.names = NULL)
      out$small_expected <- any(ht$expected < 5)
    }
  } else {
    need_numeric(data, x, "The first variable")
    xv <- data[[x]]
    if (test == "t1") {
      out$test <- stats::t.test(xv, mu = mu, alternative = alternative, conf.level = conf_level)
      out$xv <- xv
    } else if (test == "shapiro") {
      xs <- stats::na.omit(xv)
      if (length(xs) < 3L || length(xs) > 5000L) {
        stop("Shapiro-Wilk needs between 3 and 5000 non-missing values.", call. = FALSE)
      }
      out$test <- stats::shapiro.test(xs)
      out$xv <- xv
    } else if (test == "tpair" || (test == "wilcox" && !is.null(y) && detect_type(data[[y]]) == "numeric")) {
      need_numeric(data, y, "The second variable")
      ok <- stats::complete.cases(xv, data[[y]])
      a <- xv[ok]; b <- data[[y]][ok]
      out$kind <- if (test == "wilcox") "wilcox_paired" else "tpair"
      out$test <- if (test == "wilcox") {
        suppressWarnings(stats::wilcox.test(a, b, paired = TRUE, alternative = alternative,
                                            conf.int = TRUE, conf.level = conf_level))
      } else {
        stats::t.test(a, b, paired = TRUE, alternative = alternative, conf.level = conf_level)
      }
      out$diff <- a - b
      out$extra[["Pair summary"]] <- round_df(data.frame(
        Measure = c(x, y, "Difference"), N = length(a),
        Mean = c(mean(a), mean(b), mean(a - b)),
        `Std. dev.` = c(stats::sd(a), stats::sd(b), stats::sd(a - b)),
        check.names = FALSE), 4)
    } else if (test == "wilcox" && is.null(y)) {
      out$kind <- "wilcox1"
      out$test <- suppressWarnings(stats::wilcox.test(xv, mu = mu, alternative = alternative,
                                                      conf.int = TRUE, conf.level = conf_level))
      out$xv <- xv
    } else {
      # independent groups: t2, wilcox, var (2 groups) and kruskal (2 or more)
      if (is.null(y)) stop("Add a grouping variable as the second variable.", call. = FALSE)
      if (detect_type(data[[y]]) != "categorical") {
        stop("The second variable must be categorical (the groups).", call. = FALSE)
      }
      g <- if (test == "kruskal") droplevels(data[[y]]) else two_groups(data[[y]], y)
      d <- data.frame(v = xv, g = g)
      d <- d[stats::complete.cases(d), ]
      d$g <- droplevels(d$g)
      if (test == "kruskal") {
        if (nlevels(d$g) < 2L) stop("At least 2 groups need non-missing values.", call. = FALSE)
      } else if (nlevels(d$g) != 2L) stop("Both groups need non-missing values.", call. = FALSE)
      out$kind <- test
      out$test <- switch(test,
        t2 = stats::t.test(v ~ g, data = d, var.equal = var_equal,
                           alternative = alternative, conf.level = conf_level),
        wilcox = suppressWarnings(stats::wilcox.test(v ~ g, data = d,
                   alternative = alternative, conf.int = TRUE, conf.level = conf_level)),
        var = stats::var.test(v ~ g, data = d, alternative = alternative,
                              conf.level = conf_level),
        kruskal = stats::kruskal.test(v ~ g, data = d)
      )
      out$d <- d
      out$extra[["Group summary"]] <- group_summary(d$v, d$g)
      if (test == "kruskal" && nlevels(d$g) > 2L) {
        pw <- pairwise_table(d$v, d$g, "wilcox", adjust)
        out$pairwise <- pw
        out$adjust <- adjust
        pw <- round_df(pw[-1], 4)
        pw[["p raw"]] <- fmt_p(out$pairwise[["p raw"]])
        pw[["p adj"]] <- fmt_p(out$pairwise[["p adj"]])
        out$extra[[sprintf("Pairwise Wilcoxon tests (%s)", adjust_label(adjust))]] <- pw
      }
    }
  }
  out$table <- round_df(tidy_htest(out$test), 4)
  out$table[["p-value"]] <- fmt_p(out$test$p.value)
  out
}

#' Run the same test for several first variables and adjust the p-values.
#'
#' Variables where the test cannot be computed are skipped and listed in
#' `failed`; the adjustment is over the tests that did run.
#'
#' @param xs Character vector of first variables.
#' @param adjust A `stats::p.adjust` method.
#' @return List with `kind = "multi"`, `table` (one row per variable), `runs`
#'   (the single-test results), `pvals`, `adjusted`, `failed`, `adjust`, `test`.
#' @noRd
calc_test_multi <- function(data, xs, y = NULL, test = "t1", alternative = "two.sided",
                            mu = 0, conf_level = 0.95, var_equal = FALSE, adjust = "holm") {
  adjust <- adjust_method(adjust)
  if (!test %in% multi_tests) {
    stop("This test compares two variables, so it takes a single first variable. ",
         "Choose one variable, or pick another test.", call. = FALSE)
  }
  if (test == "wilcox" && length(y) && detect_type(data[[y]]) == "numeric") {
    stop("With several first variables the Wilcoxon test needs a grouping (categorical) second variable.",
         call. = FALSE)
  }
  runs <- list(); failed <- character()
  for (x in xs) {
    r <- tryCatch(
      calc_test(data, x, y, test, alternative, mu, conf_level, var_equal, adjust),
      error = function(e) e)
    if (inherits(r, "error")) failed[x] <- conditionMessage(r) else runs[[x]] <- r
  }
  if (!length(runs)) stop(unname(failed[1]), call. = FALSE)
  raw <- vapply(runs, function(r) as.numeric(r$test$p.value), numeric(1))
  adj <- stats::p.adjust(raw, method = adjust)
  alpha <- 1 - conf_level
  tab <- data.frame(
    Variable = names(runs),
    Statistic = vapply(runs, function(r) as.numeric(c(unname(r$test$statistic), NA)[1]), numeric(1)),
    `p-value` = raw, `Adjusted p` = adj,
    Significant = ifelse(adj < alpha, "Yes", "No"),
    check.names = FALSE, row.names = NULL, stringsAsFactors = FALSE)
  tab <- round_df(tab, 4)
  tab[["p-value"]] <- fmt_p(raw)
  tab[["Adjusted p"]] <- fmt_p(adj)
  list(kind = "multi", test_kind = test, x = names(runs), y = y, runs = runs, table = tab,
       pvals = raw, adjusted = adj, failed = failed, adjust = adjust, alpha = alpha,
       method = runs[[1]]$test$method)
}
