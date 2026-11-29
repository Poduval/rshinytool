# ==== Correlation & regression engine (no Shiny) ====

coef_label <- c(pearson = "r", spearman = "rho", kendall = "tau")

#' Correlation matrix plus pairwise tests.
#' @noRd
calc_correlation <- function(data, vars, method = "pearson", conf_level = 0.95) {
  if (length(vars) < 2L) stop("Add at least two numeric variables.", call. = FALSE)
  if (any(vapply(data[vars], detect_type, character(1)) != "numeric")) {
    stop("Correlation needs numeric variables only.", call. = FALSE)
  }
  d <- data[vars]
  r <- suppressWarnings(stats::cor(d, use = "pairwise.complete.obs", method = method))
  lab <- coef_label[[method]]
  pairs <- utils::combn(vars, 2L, simplify = FALSE)
  rows <- lapply(pairs, function(p) {
    ok <- stats::complete.cases(d[[p[1]]], d[[p[2]]])
    ct <- suppressWarnings(stats::cor.test(d[[p[1]]][ok], d[[p[2]]][ok], method = method,
                                           conf.level = conf_level, exact = FALSE))
    data.frame(`Variable 1` = p[1], `Variable 2` = p[2], coef = unname(ct$estimate),
               N = sum(ok), `p-value` = ct$p.value,
               `CI lower` = if (!is.null(ct$conf.int)) ct$conf.int[1] else NA_real_,
               `CI upper` = if (!is.null(ct$conf.int)) ct$conf.int[2] else NA_real_,
               check.names = FALSE, stringsAsFactors = FALSE)
  })
  tab <- do.call(rbind, rows)
  names(tab)[names(tab) == "coef"] <- lab
  p_raw <- tab[["p-value"]]
  tab <- round_df(tab, 4)
  tab[["p-value"]] <- fmt_p(p_raw)
  if (all(is.na(tab[["CI lower"]]))) tab[c("CI lower", "CI upper")] <- NULL
  mat <- data.frame(Variable = rownames(r), round(as.data.frame(r), 4),
                    check.names = FALSE, row.names = NULL)
  list(data = d, matrix = r, table = tab, matrix_table = mat, p_min = min(p_raw, na.rm = TRUE),
       label = lab, method = method)
}

#' Linear regression with tidy outputs.
#' @noRd
calc_regression <- function(data, response, predictors, conf_level = 0.95) {
  d <- stats::na.omit(data[c(response, predictors)])
  d[] <- lapply(d, function(x) if (is.factor(x)) droplevels(x) else x)
  if (nrow(d) <= length(predictors) + 1L) {
    stop("Not enough complete rows to fit the model.", call. = FALSE)
  }
  fit <- stats::lm(make_formula(response, predictors), data = d)
  s <- summary(fit)
  ci <- stats::confint(fit, level = conf_level)
  cf <- s$coefficients
  coefs <- data.frame(Term = gsub("`", "", rownames(cf)), cf, ci, check.names = FALSE, row.names = NULL)
  names(coefs) <- c("Term", "Estimate", "Std. error", "t", "p-value", "CI lower", "CI upper")
  p_raw <- coefs[["p-value"]]
  coefs <- round_df(coefs, 4)
  coefs[["p-value"]] <- fmt_p(p_raw)

  f <- s$fstatistic
  p_model <- if (is.null(f)) NA_real_ else stats::pf(f[1], f[2], f[3], lower.tail = FALSE)
  model <- data.frame(
    Statistic = c("Observations", "R-squared", "Adjusted R-squared", "Residual std. error",
                  "F", "F df (num, den)", "Model p-value", "AIC"),
    Value = c(nrow(d), round(s$r.squared, 4), round(s$adj.r.squared, 4), round(s$sigma, 4),
              if (is.null(f)) "" else round(f[1], 4),
              if (is.null(f)) "" else paste(f[2], f[3], sep = ", "),
              fmt_p(p_model), round(stats::AIC(fit), 2)),
    stringsAsFactors = FALSE)
  at <- stats::anova(fit)
  at_tab <- tidy_matrix(at)
  names(at_tab) <- c("Term", "Df", "Sum Sq", "Mean Sq", "F", "p-value")
  at_p <- at_tab[["p-value"]]
  at_tab <- round_df(at_tab, 4)
  at_tab[["p-value"]] <- ifelse(is.na(at_p), "", fmt_p(at_p))
  list(fit = fit, data = d, response = response, predictors = predictors, coefs = coefs,
       model = model, anova = at_tab, p_model = p_model, r2 = s$r.squared, conf_level = conf_level)
}
