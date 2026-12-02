# ==== ANOVA: module spec ====

posthoc_choices <- c(
  "Tukey HSD (all pairs, own adjustment)" = "tukey",
  "Pairwise t-tests (pooled SD)" = "t",
  "Pairwise Wilcoxon (rank-based)" = "wilcox"
)

analysis_anova <- function() {
  Analysis(
    id = "anova",
    title = "ANOVA",
    description = "Compare means across one or two factors with adjusted post-hoc comparisons (Tukey, Holm, Bonferroni, FDR), assumption checks and diagnostic plots.",
    icon = "bars",
    roles = list(
      RoleSpec("response", "Response", "numeric", hint = "The numeric outcome to compare"),
      RoleSpec("factors", "Factors", "categorical", multiple = TRUE,
               hint = "One or two grouping variables")
    ),
    options_ui = function(opt) {
      tagList(
        checkboxInput(opt("interaction"), "Include interaction (two factors)", FALSE),
        checkboxInput(opt("posthoc"), "Post-hoc pairwise comparisons", TRUE),
        selectInput(opt("posthoc_method"), "Post-hoc method", choices = posthoc_choices),
        selectInput(opt("adjust"), "p-value adjustment (pairwise t / Wilcoxon)", choices = adjust_choices),
        sliderInput(opt("alpha"), "Significance level (alpha)", 0.01, 0.10, 0.05, step = 0.01)
      )
    },
    plot_options_ui = function(popt) {
      tags$p(class = "muted", "Boxplot, means, Tukey and residual plots are produced automatically.")
    },
    run = run_anova,
    script = script_anova,
    info = info_anova(),
    method_help = method_help_anova
  )
}

run_anova <- function(data, roles, opts) {
  alpha <- opt_num(opts, "alpha", 0.05)
  res <- calc_anova(data, role_vars(roles, "response"), role_vars(roles, "factors"),
                    interaction = opt_flag(opts, "interaction"),
                    posthoc = opt_flag(opts, "posthoc", TRUE), alpha = alpha,
                    posthoc_method = opt_chr(opts, "posthoc_method", "tukey"),
                    adjust = opt_chr(opts, "adjust", "holm"))
  tables <- c(list("ANOVA table" = res$anova), res$means)
  if (!is.null(res$assumptions)) tables[["Assumption checks"]] <- res$assumptions
  if (!is.null(res$tukey)) {
    tk <- round_df(res$tukey, 4)
    tk[["p adj"]] <- fmt_p(res$tukey[["p adj"]])
    tables[["Tukey HSD"]] <- tk
  }
  if (!is.null(res$pairwise)) {
    pw <- round_df(res$pairwise, 4)
    pw[["p raw"]] <- fmt_p(res$pairwise[["p raw"]])
    pw[["p adj"]] <- fmt_p(res$pairwise[["p adj"]])
    tables[[posthoc_title(res)]] <- pw
  }
  if (!is.null(res$kruskal)) tables[["Kruskal-Wallis (non-parametric)"]] <- {
    k <- round_df(tidy_htest(res$kruskal), 4); k[["p-value"]] <- fmt_p(res$kruskal$p.value); k }
  notes <- "Sums of squares are sequential (Type I); results for unbalanced two-factor designs depend on term order."
  if (!is.null(res$pairwise) && length(res$factors) == 2L) {
    notes <- c(notes, "Pairwise comparisons treat each factor on its own (main effects); they ignore the other factor and the interaction.")
  }
  if (!is.null(res$pairwise) && res$adjust == "none") {
    notes <- c(notes, "Pairwise p-values are unadjusted: with many comparisons, some will look significant by chance.")
  }
  plots <- list("Boxplot" = plot_anova_box, "Means plot" = plot_anova_means)
  plots[[if (!is.null(res$pairwise)) "Pairwise comparisons" else "Tukey HSD"]] <- plot_anova_tukey
  plots[["Residuals vs fitted"]] <- plot_anova_resid
  plots[["Normal Q-Q"]] <- plot_anova_qq
  AnalysisResult(
    tables = tables,
    plots = plots,
    notes = notes,
    methods = methods_anova(res),
    summary = interpret_p(res$p_first, alpha, sprintf("differing means across %s", role_vars(roles, "factors")[1])),
    payload = list(res = res),
    pvalues = anova_pvalues(res)
  )
}

# The F-test p-value of every model term (the residual row has none).
anova_pvalues <- function(res) {
  p <- res$term_p
  stats::setNames(unname(p), sprintf("ANOVA: %s", names(p)))
}

posthoc_title <- function(res) {
  sprintf("Pairwise %s (%s)", if (res$posthoc_method == "wilcox") "Wilcoxon tests" else "t-tests",
          adjust_label(res$adjust))
}

methods_anova <- function(res) {
  nf <- length(res$factors)
  inter <- any(grepl(":", res$anova$Term, fixed = TRUE))
  checks <- res$assumptions$Check %||% character()
  check_txt <- c(
    if (any(grepl("Bartlett", checks))) "homogeneity of variances with Bartlett's test",
    if (any(grepl("Shapiro", checks))) "normality of the residuals with the Shapiro-Wilk test")
  c(sprintf("A %s analysis of variance (ANOVA) was fitted with %s as the outcome and %s as %s%s.",
            c("one-way", "two-way")[[nf]], res$response, methods_and(res$factors),
            if (nf == 1L) "the factor" else "factors",
            if (inter) ", including their interaction" else ""),
    if (nf == 2L) "Sums of squares are sequential (Type I).",
    if (length(check_txt)) sprintf("Model assumptions were checked: %s.", methods_and(check_txt)),
    if (!is.null(res$tukey)) sprintf(
      "Post-hoc pairwise comparisons used Tukey's honestly significant difference (HSD) test with a family-wise confidence level of %s%%.",
      fmt_num(100 * (1 - res$alpha))),
    if (!is.null(res$pairwise)) sprintf(
      "Post-hoc pairwise comparisons of each factor's levels used %s with %s p-value adjustment, which controls %s.",
      if (res$posthoc_method == "wilcox") "Wilcoxon rank-sum tests" else "t-tests with a pooled standard deviation",
      adjust_label(res$adjust), adjust_controls(res$adjust)),
    if (!is.null(res$kruskal)) "The non-parametric Kruskal-Wallis test is reported as a check that does not assume normality.",
    sprintf("The analysis used %s complete observations.", format(nrow(res$data), big.mark = ",")),
    methods_alpha(res$alpha))
}
