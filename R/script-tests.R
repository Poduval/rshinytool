# ==== Hypothesis tests: R script ====
# Mirrors calc_test(): the same branches, with the stats function called directly.

script_tests <- function(df, name, id, roles, opts) {
  conf <- script_num(opt_num(opts, "conf", 0.95))
  test <- opt_chr(opts, "test", "t1")
  alt <- script_str(opt_chr(opts, "alternative", "two.sided"))
  mu <- script_num(opt_num(opts, "mu", 0))
  var_equal <- script_lgl(opt_flag(opts, "var_equal"))
  x <- role_vars(roles, "x")
  y <- role_vars(roles, "y")
  X <- script_col(name, x)
  Y <- if (length(y)) script_col(name, y)
  numeric_y <- length(y) > 0L && detect_type(df[[y]]) == "numeric"
  adjust <- adjust_method(opt_chr(opts, "adjust", "holm"))

  if (length(x) > 1L && test %in% multi_tests) {
    return(script_tests_multi(name, id, x, y, test, list(
      alt = alt, conf = conf, mu = mu, var_equal = var_equal,
      alpha = script_num(1 - opt_num(opts, "conf", 0.95)), adjust = adjust)))
  }
  if (test == "chisq") {
    return(c(
      sprintf("%s_table <- table(droplevels(%s), droplevels(%s))", id, X, Y),
      sprintf("%s <- chisq.test(%s_table)", id, id),
      sprintf("print(%s)", id),
      sprintf("print(%s$expected)   # expected counts", id),
      sprintf("mosaicplot(%s_table, main = %s, color = TRUE)", id, script_str(paste(x, "by", y)))))
  }
  if (test == "fisher") {
    return(c(
      sprintf("%s_table <- table(droplevels(%s), droplevels(%s))", id, X, Y),
      sprintf("%s <- fisher.test(%s_table, alternative = %s, conf.level = %s)", id, id, alt, conf),
      sprintf("print(%s)", id),
      sprintf("mosaicplot(%s_table, main = %s, color = TRUE)", id, script_str(paste(x, "by", y)))))
  }
  if (test == "mcnemar") {
    return(c(
      sprintf("%s_levels <- union(levels(droplevels(%s)), levels(droplevels(%s)))", id, X, Y),
      sprintf("%s_table <- table(factor(%s, levels = %s_levels), factor(%s, levels = %s_levels))", id, X, id, Y, id),
      sprintf("%s <- mcnemar.test(%s_table)", id, id),
      sprintf("print(%s)", id),
      sprintf("mosaicplot(%s_table, main = %s, color = TRUE)", id, script_str(paste(x, "by", y)))))
  }
  if (test == "kruskal") {
    return(c(
      sprintf("%s_data <- na.omit(data.frame(v = %s, g = droplevels(%s)))", id, X, Y),
      sprintf("%s_data$g <- droplevels(%s_data$g)", id, id),
      sprintf("%s <- kruskal.test(v ~ g, data = %s_data)", id, id),
      sprintf("print(%s)", id),
      sprintf("print(t(sapply(split(%s_data$v, %s_data$g), function(z)", id, id),
      "  c(N = length(z), Mean = mean(z), \"Std. dev.\" = sd(z), Median = median(z)))))",
      sprintf("if (nlevels(%s_data$g) > 2) print(suppressWarnings(pairwise.wilcox.test(%s_data$v, %s_data$g, p.adjust.method = %s)))",
              id, id, id, script_str(adjust)),
      sprintf("boxplot(v ~ g, data = %s_data, xlab = %s, ylab = %s)", id, script_str(y), script_str(x))))
  }
  if (test == "t1") {
    return(c(
      sprintf("%s <- t.test(%s, mu = %s, alternative = %s, conf.level = %s)", id, X, mu, alt, conf),
      sprintf("print(%s)", id),
      sprintf("hist(%s, main = %s, xlab = %s)", X, script_str(x), script_str(x)),
      sprintf("qqnorm(%s); qqline(%s)", X, X)))
  }
  if (test == "shapiro") {
    return(c(
      sprintf("%s <- shapiro.test(na.omit(%s))", id, X),
      sprintf("print(%s)", id),
      sprintf("qqnorm(%s); qqline(%s)", X, X)))
  }
  if (test == "tpair" || (test == "wilcox" && numeric_y)) {
    call <- if (test == "wilcox") {
      sprintf("wilcox.test(%s_a[%s_ok], %s_b[%s_ok], paired = TRUE, alternative = %s, conf.int = TRUE, conf.level = %s)",
              id, id, id, id, alt, conf)
    } else {
      sprintf("t.test(%s_a[%s_ok], %s_b[%s_ok], paired = TRUE, alternative = %s, conf.level = %s)",
              id, id, id, id, alt, conf)
    }
    return(c(
      sprintf("%s_a <- %s", id, X), sprintf("%s_b <- %s", id, Y),
      sprintf("%s_ok <- complete.cases(%s_a, %s_b)", id, id, id),
      sprintf("%s <- %s", id, call),
      sprintf("print(%s)", id),
      sprintf("%s_diff <- %s_a[%s_ok] - %s_b[%s_ok]", id, id, id, id, id),
      sprintf("hist(%s_diff, main = \"Paired differences\", xlab = \"Difference\")", id),
      sprintf("qqnorm(%s_diff); qqline(%s_diff)", id, id)))
  }
  if (test == "wilcox" && !length(y)) {
    return(c(
      sprintf("%s <- wilcox.test(%s, mu = %s, alternative = %s, conf.int = TRUE, conf.level = %s)", id, X, mu, alt, conf),
      sprintf("print(%s)", id),
      sprintf("hist(%s, main = %s, xlab = %s)", X, script_str(x), script_str(x))))
  }
  # two independent groups: t2, wilcox, var
  call <- switch(test,
    t2 = sprintf("t.test(v ~ g, data = %s_data, var.equal = %s, alternative = %s, conf.level = %s)", id, var_equal, alt, conf),
    wilcox = sprintf("wilcox.test(v ~ g, data = %s_data, alternative = %s, conf.int = TRUE, conf.level = %s)", id, alt, conf),
    var = sprintf("var.test(v ~ g, data = %s_data, alternative = %s, conf.level = %s)", id, alt, conf))
  c(sprintf("%s_data <- na.omit(data.frame(v = %s, g = droplevels(%s)))", id, X, Y),
    sprintf("%s_data$g <- droplevels(%s_data$g)", id, id),
    sprintf("%s <- %s", id, call),
    sprintf("print(%s)", id),
    sprintf("print(t(sapply(split(%s_data$v, %s_data$g), function(z)", id, id),
    "  c(N = length(z), Mean = mean(z), \"Std. dev.\" = sd(z), Median = median(z)))))",
    sprintf("boxplot(v ~ g, data = %s_data, xlab = %s, ylab = %s)", id, script_str(y), script_str(x)))
}

# The same test for several first variables, then p.adjust() over them (mirrors
# calc_test_multi(); the app skips variables where the test cannot be computed,
# the script would stop there).
script_tests_multi <- function(name, id, xs, y, test, o) {
  Y <- if (length(y)) script_col(name, y)
  fill <- function(txt) {
    subs <- list(MU = o$mu, ALT = o$alt, CONF = o$conf, EQ = o$var_equal)
    for (k in names(subs)) txt <- gsub(sprintf("%%%s%%", k), subs[[k]], txt, fixed = TRUE)
    txt
  }
  group_call <- c(
    t2 = "t.test(v ~ g, data = d, var.equal = %EQ%, alternative = %ALT%, conf.level = %CONF%)",
    wilcox = "wilcox.test(v ~ g, data = d, alternative = %ALT%, conf.int = TRUE, conf.level = %CONF%)",
    var = "var.test(v ~ g, data = d, alternative = %ALT%, conf.level = %CONF%)",
    kruskal = "kruskal.test(v ~ g, data = d)")
  one <- c(
    t1 = "t.test(x, mu = %MU%, alternative = %ALT%, conf.level = %CONF%)",
    shapiro = "shapiro.test(na.omit(x))")
  if (test == "wilcox" && !length(y)) {
    one <- c(one, wilcox = "wilcox.test(x, mu = %MU%, alternative = %ALT%, conf.int = TRUE, conf.level = %CONF%)")
  }
  fun <- if (test %in% names(one)) {
    c(sprintf("  x <- %s[[var]]", name), sprintf("  suppressWarnings(%s)", fill(one[[test]])))
  } else if (test %in% names(group_call)) {
    c(sprintf("  d <- na.omit(data.frame(v = %s[[var]], g = droplevels(%s)))", name, Y),
      "  d$g <- droplevels(d$g)",
      sprintf("  suppressWarnings(%s)", fill(group_call[[test]])))
  } else {
    tab <- if (test == "mcnemar") c(
      sprintf("  lv <- union(levels(droplevels(%s[[var]])), levels(droplevels(%s)))", name, Y),
      sprintf("  tab <- table(factor(%s[[var]], levels = lv), factor(%s, levels = lv))", name, Y))
    else sprintf("  tab <- table(droplevels(%s[[var]]), droplevels(%s))", name, Y)
    call <- switch(test, chisq = "chisq.test(tab)", mcnemar = "mcnemar.test(tab)",
                   fisher = fill("fisher.test(tab, alternative = %ALT%, conf.level = %CONF%)"))
    c(tab, sprintf("  suppressWarnings(%s)", call))
  }
  c(sprintf("%s_vars <- %s", id, script_chr(xs)),
    sprintf("%s_test <- function(var) {", id), fun, "}",
    sprintf("%s_runs <- setNames(lapply(%s_vars, %s_test), %s_vars)", id, id, id, id),
    sprintf("%s_p <- sapply(%s_runs, function(h) h$p.value)", id, id),
    sprintf("%s <- data.frame(Variable = %s_vars,", id, id),
    sprintf("  Statistic = sapply(%s_runs, function(h) c(unname(h$statistic), NA)[1]),", id),
    sprintf("  `p-value` = %s_p, `Adjusted p` = p.adjust(%s_p, method = %s),", id, id, script_str(o$adjust)),
    "  check.names = FALSE, row.names = NULL)",
    sprintf("print(%s)", id),
    sprintf("barplot(rbind(-log10(%s$`p-value`), -log10(%s$`Adjusted p`)), beside = TRUE,", id, id),
    sprintf("        names.arg = %s_vars, las = 2, ylab = \"-log10(p)\",", id),
    "        legend.text = c(\"Unadjusted\", \"Adjusted\"))",
    sprintf("abline(h = -log10(%s), lty = 2)   # significance level", o$alpha))
}
