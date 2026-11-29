# ==== Correlation & regression: R script ====
# Mirrors calc_correlation() and calc_regression().

script_regression <- function(df, name, id, roles, opts) {
  conf <- opt_num(opts, "conf", 0.95)
  response <- role_vars(roles, "response")
  preds <- role_vars(roles, "predictors")

  if (!length(response)) {
    method <- opt_chr(opts, "method", "pearson")
    d <- sprintf("%s_data", id)
    return(c(
      sprintf("%s_data <- %s", id, script_cols(name, preds)),
      sprintf("%s <- cor(%s, use = \"pairwise.complete.obs\", method = %s)", id, d, script_str(method)),
      sprintf("print(round(%s, 4))", id),
      sprintf("%s_tests <- do.call(rbind, lapply(combn(%s, 2, simplify = FALSE), function(p) {", id, script_chr(preds)),
      sprintf("  ok <- complete.cases(%s[[p[1]]], %s[[p[2]]])", d, d),
      sprintf("  ct <- suppressWarnings(cor.test(%s[[p[1]]][ok], %s[[p[2]]][ok], method = %s,", d, d, script_str(method)),
      sprintf("                                  conf.level = %s, exact = FALSE))", script_num(conf)),
      "  data.frame(`Variable 1` = p[1], `Variable 2` = p[2], estimate = unname(ct$estimate), N = sum(ok),",
      "             `p-value` = ct$p.value,",
      "             `CI lower` = if (is.null(ct$conf.int)) NA_real_ else ct$conf.int[1],",
      "             `CI upper` = if (is.null(ct$conf.int)) NA_real_ else ct$conf.int[2],",
      "             check.names = FALSE)",
      "}))",
      sprintf("print(%s_tests)", id),
      sprintf("pairs(%s, main = \"Scatter matrix\")", d)))
  }

  d <- sprintf("%s_data", id)
  out <- c(
    sprintf("%s <- na.omit(%s)", d, script_cols(name, c(response, preds))),
    sprintf("%s[] <- lapply(%s, function(x) if (is.factor(x)) droplevels(x) else x)", d, d),
    sprintf("%s <- lm(%s ~ %s, data = %s)", id, script_bq(response), paste(script_bq(preds), collapse = " + "), d),
    sprintf("print(summary(%s))", id),
    sprintf("print(confint(%s, level = %s))", id, script_num(conf)),
    sprintf("print(anova(%s))", id),
    sprintf("cat(\"AIC:\", AIC(%s), \"\\n\")", id),
    "", "# Plots (simplified versions of the figures in the app)")
  if (length(preds) == 1L && is.numeric(df[[preds]])) {
    out <- c(out, sprintf("plot(%s, %s, xlab = %s, ylab = %s); abline(%s)",
                          script_col(d, preds), script_col(d, response), script_str(preds), script_str(response), id))
  }
  c(out, sprintf("plot(%s, which = c(1, 2, 3, 5))   # diagnostics", id))
}
