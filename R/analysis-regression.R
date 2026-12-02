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
    run = run_regression,
    script = script_regression,
    info = info_regression(),
    method_help = method_help_regression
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
      payload = list(res = res), methods = methods_correlation(res, conf)))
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
    payload = list(res = res), methods = methods_regression(res, conf))
}

methods_correlation <- function(res, conf) {
  vars <- colnames(res$matrix)
  name <- c(pearson = "Pearson's product-moment", spearman = "Spearman's rank",
            kendall = "Kendall's rank")[[res$method]]
  c(sprintf("%s correlation coefficients were computed for all pairs of %s using pairwise complete observations.",
            name, methods_and(vars)),
    sprintf("Each coefficient was tested against zero with a two-sided test%s.",
            if (res$method == "pearson") "" else " (asymptotic p-values)"),
    if (res$method == "pearson") sprintf(
      "The %s are based on Fisher's z transformation.", methods_conf(conf)),
    methods_alpha(1 - conf))
}

methods_regression <- function(res, conf) {
  d <- res$data
  preds <- res$predictors
  facs <- preds[vapply(d[preds], is.factor, logical(1))]
  refs <- vapply(facs, function(v) sprintf("%s (reference: %s)", v, levels(d[[v]])[[1]]), character(1))
  c(sprintf("A %s linear regression (ordinary least squares) was fitted with %s as the outcome and %s as %s (%s complete observations).",
            if (length(preds) == 1L) "simple" else "multiple", res$response, methods_and(preds),
            methods_plural("predictor", length(preds)), format(nrow(d), big.mark = ",")),
    if (length(facs)) sprintf("Categorical predictors were entered as indicator variables using treatment contrasts: %s.",
                              methods_and(refs)),
    sprintf("Coefficients are reported with %s; overall fit is summarised by R\u00b2, adjusted R\u00b2, the residual standard error, the overall F test and the Akaike information criterion (AIC).",
            methods_conf(conf)),
    "Model assumptions were assessed graphically with residuals-versus-fitted, normal Q-Q, scale-location and residuals-versus-leverage plots.",
    methods_alpha(1 - conf))
}
