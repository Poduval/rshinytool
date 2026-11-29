# ==== Correlation & regression: module spec ====

analysis_regression <- function() {
  Analysis(
    id = "regression",
    title = "Correlation & regression",
    description = "Explore relationships: correlation matrices, or a linear regression with coefficients, model fit and diagnostics.",
    icon = "trend",
    roles = list(
      RoleSpec("response", "Response (Y)", "numeric", required = FALSE,
               hint = "Optional: add for regression, leave empty for correlation only"),
      RoleSpec("predictors", "Predictors (X)", "any", multiple = TRUE,
               hint = "Regression predictors, or the variables to correlate")
    ),
    options_ui = function(opt) {
      tagList(
        selectInput(opt("method"), "Correlation method",
                    choices = c("Pearson" = "pearson", "Spearman" = "spearman", "Kendall" = "kendall")),
        sliderInput(opt("conf"), "Confidence level", 0.80, 0.99, 0.95, step = 0.01)
      )
    },
    plot_options_ui = function(popt) {
      tags$p(class = "muted", "Plots depend on the mode: scatter matrix and heatmap, or fit and diagnostics.")
    },
    run = run_regression
  )
}

run_regression <- function(data, roles, opts) {
  conf <- opt_num(opts, "conf", 0.95)
  response <- role_vars(roles, "response")
  preds <- role_vars(roles, "predictors")
  if (!length(response)) {
    res <- calc_correlation(data, preds, opt_chr(opts, "method", "pearson"), conf)
    return(AnalysisResult(
      tables = list("Correlation matrix" = res$matrix_table, "Pairwise tests" = res$table),
      plots = list("Scatter matrix" = plot_cor_pairs, "Heatmap" = plot_cor_heat),
      notes = if (any(is.na(data[preds]))) "Pairs use all rows complete for that pair." else character(),
      summary = interpret_p(res$p_min, 1 - conf, "a correlation (smallest p-value shown)"),
      payload = list(res = res)))
  }
  res <- calc_regression(data, response, preds, conf)
  AnalysisResult(
    tables = list("Coefficients" = res$coefs, "Model fit" = res$model, "ANOVA" = res$anova),
    plots = list("Fit" = plot_reg_fit,
                 "Residuals vs fitted" = plot_reg_diag(1, "Residuals vs fitted"),
                 "Normal Q-Q" = plot_reg_diag(2, "Normal Q-Q"),
                 "Scale-location" = plot_reg_diag(3, "Scale-location"),
                 "Residuals vs leverage" = plot_reg_diag(5, "Residuals vs leverage")),
    summary = sprintf("The model explains %.1f%% of the variance in %s. %s", 100 * res$r2, response,
                      interpret_p(res$p_model, 1 - conf, "a linear relationship")),
    payload = list(res = res))
}
