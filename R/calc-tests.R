# ==== Hypothesis tests engine (no Shiny) ====

test_choices <- c(
  "One-sample t-test" = "t1",
  "Two-sample t-test (compare 2 groups)" = "t2",
  "Paired t-test (two numeric measurements)" = "tpair",
  "Wilcoxon / Mann-Whitney (non-parametric)" = "wilcox",
  "F-test for equal variances (2 groups)" = "var",
  "Shapiro-Wilk normality test" = "shapiro",
  "Chi-square test of independence" = "chisq"
)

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
#' @return List: `test` (htest), `table`, `extra` (named list of tables),
#'   `kind`, plus the vectors needed for plotting.
#' @noRd
calc_test <- function(data, x, y = NULL, test = "t1", alternative = "two.sided",
                      mu = 0, conf_level = 0.95, var_equal = FALSE) {
  y <- if (length(y)) y else NULL
  out <- list(kind = test, x = x, y = y, mu = mu, extra = list(), alpha = 1 - conf_level)

  if (test == "chisq") {
    if (is.null(y)) stop("Add a second variable for the chi-square test.", call. = FALSE)
    if (detect_type(data[[x]]) != "categorical" || detect_type(data[[y]]) != "categorical") {
      stop("The chi-square test needs two categorical variables.", call. = FALSE)
    }
    tab <- table(droplevels(data[[x]]), droplevels(data[[y]]))
    ht <- suppressWarnings(stats::chisq.test(tab))
    out$test <- ht
    out$tab <- tab
    obs <- as.data.frame.matrix(tab)
    out$extra[["Observed counts"]] <- cbind(Level = rownames(obs), obs, row.names = NULL)
    ex <- as.data.frame.matrix(round(ht$expected, 2))
    out$extra[["Expected counts"]] <- cbind(Level = rownames(ex), ex, row.names = NULL)
    out$small_expected <- any(ht$expected < 5)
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
      # two independent groups: t2, wilcox, var
      if (is.null(y)) stop("Add a grouping variable as the second variable.", call. = FALSE)
      if (detect_type(data[[y]]) != "categorical") {
        stop("The second variable must be categorical (the 2 groups).", call. = FALSE)
      }
      g <- two_groups(data[[y]], y)
      d <- data.frame(v = xv, g = g)
      d <- d[stats::complete.cases(d), ]
      d$g <- droplevels(d$g)
      if (nlevels(d$g) != 2L) stop("Both groups need non-missing values.", call. = FALSE)
      out$kind <- test
      out$test <- switch(test,
        t2 = stats::t.test(v ~ g, data = d, var.equal = var_equal,
                           alternative = alternative, conf.level = conf_level),
        wilcox = suppressWarnings(stats::wilcox.test(v ~ g, data = d,
                   alternative = alternative, conf.int = TRUE, conf.level = conf_level)),
        var = stats::var.test(v ~ g, data = d, alternative = alternative,
                              conf.level = conf_level)
      )
      out$d <- d
      out$extra[["Group summary"]] <- group_summary(d$v, d$g)
    }
  }
  out$table <- round_df(tidy_htest(out$test), 4)
  out$table[["p-value"]] <- fmt_p(out$test$p.value)
  out
}
