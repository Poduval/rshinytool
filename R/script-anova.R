# ==== ANOVA: R script ====
# Mirrors calc_anova().

script_anova <- function(df, name, id, roles, opts) {
  response <- role_vars(roles, "response")
  factors <- role_vars(roles, "factors")
  alpha <- opt_num(opts, "alpha", 0.05)
  interaction <- opt_flag(opts, "interaction") && length(factors) == 2L
  posthoc <- opt_flag(opts, "posthoc", TRUE)
  terms <- script_bq(factors)
  if (interaction) terms <- c(terms, paste(script_bq(factors), collapse = ":"))
  d <- sprintf("%s_data", id)
  resp <- script_col(d, response)
  grp <- if (length(factors) == 1L) script_col(d, factors) else
    sprintf("interaction(%s, drop = TRUE)", script_cols(d, factors))
  summ <- "function(z) c(N = length(z), Mean = mean(z), \"Std. dev.\" = sd(z), Median = median(z))"

  out <- c(
    sprintf("%s <- na.omit(%s)", d, script_cols(name, c(response, factors))),
    sprintf("%s[%s] <- lapply(%s[%s], droplevels)", d, script_chr(factors), d, script_chr(factors)),
    sprintf("%s <- aov(%s ~ %s, data = %s)", id, script_bq(response), paste(terms, collapse = " + "), d),
    sprintf("print(summary(%s))   # sequential (Type I) sums of squares", id))
  for (f in factors) {
    out <- c(out, sprintf("print(t(sapply(split(%s, %s), %s)))   # means by %s",
                          resp, script_col(d, f), summ, script_oneline(f)))
  }
  if (length(factors) == 2L) {
    out <- c(out, sprintf("print(t(sapply(split(%s, %s), %s)))   # cell means", resp, grp, summ))
  }
  out <- c(out,
    "# Assumption checks",
    sprintf("%s_bartlett <- tryCatch(bartlett.test(%s, %s), error = function(e) NULL)", id, resp, grp),
    sprintf("print(%s_bartlett)", id),
    sprintf("%s_resid <- residuals(%s)", id, id),
    sprintf("if (length(%s_resid) >= 3 && length(%s_resid) <= 5000) print(shapiro.test(%s_resid))", id, id, id))
  if (posthoc) {
    out <- c(out,
      sprintf("%s_tukey <- tryCatch(TukeyHSD(%s, conf.level = %s), error = function(e) NULL)", id, id, script_num(1 - alpha)),
      sprintf("print(%s_tukey)", id))
  }
  if (length(factors) == 1L) {
    out <- c(out, sprintf("print(tryCatch(kruskal.test(%s ~ %s), error = function(e) NULL))", resp, script_col(d, factors)))
  }
  c(out, "", "# Plots (simplified versions of the figures in the app)",
    sprintf("boxplot(%s ~ %s, xlab = %s, ylab = %s)", resp, grp, script_str(paste(factors, collapse = " / ")), script_str(response)),
    if (posthoc) sprintf("if (!is.null(%s_tukey)) plot(%s_tukey)", id, id),
    sprintf("plot(%s, which = 1:2)   # residuals vs fitted, normal Q-Q", id))
}
