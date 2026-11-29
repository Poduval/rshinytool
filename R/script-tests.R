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

  if (test == "chisq") {
    return(c(
      sprintf("%s_table <- table(droplevels(%s), droplevels(%s))", id, X, Y),
      sprintf("%s <- chisq.test(%s_table)", id, id),
      sprintf("print(%s)", id),
      sprintf("print(%s$expected)   # expected counts", id),
      sprintf("mosaicplot(%s_table, main = %s, color = TRUE)", id, script_str(paste(x, "by", y)))))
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
