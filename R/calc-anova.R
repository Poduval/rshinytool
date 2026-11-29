# ==== ANOVA engine (no Shiny) ====

#' One- or two-way ANOVA with post-hoc and assumption checks.
#'
#' @param data Data frame.
#' @param response Numeric response.
#' @param factors One or two categorical factors.
#' @param interaction Include the interaction (two factors only).
#' @param posthoc Compute post-hoc pairwise comparisons.
#' @param posthoc_method `"tukey"` (Tukey HSD), `"t"` (pairwise t-tests with
#'   pooled SD) or `"wilcox"` (pairwise Wilcoxon rank-sum tests). The last two
#'   compare each factor's levels on its own (main effects only).
#' @param adjust `stats::p.adjust` method for `"t"` / `"wilcox"` (Tukey has its
#'   own adjustment).
#' @param alpha Significance level (Tukey uses `1 - alpha` confidence).
#' @noRd
calc_anova <- function(data, response, factors, interaction = FALSE,
                       posthoc = TRUE, alpha = 0.05,
                       posthoc_method = "tukey", adjust = "holm") {
  posthoc_method <- if (posthoc_method %in% c("tukey", "t", "wilcox")) posthoc_method else "tukey"
  adjust <- adjust_method(adjust)
  if (length(factors) > 2L) stop("Choose at most 2 factors.", call. = FALSE)
  d <- stats::na.omit(data[c(response, factors)])
  d[factors] <- lapply(d[factors], droplevels)
  small <- factors[vapply(d[factors], nlevels, integer(1)) < 2L]
  if (length(small)) {
    stop(sprintf("Factor \"%s\" needs at least 2 levels.", small[1]), call. = FALSE)
  }
  term_str <- bq(factors)
  if (interaction && length(factors) == 2L) term_str <- c(term_str, paste(bq(factors), collapse = ":"))
  fit <- stats::aov(stats::reformulate(term_str, response = bq(response)), data = d)

  s <- summary(fit)[[1]]
  at <- data.frame(Term = trimws(rownames(s)), s, check.names = FALSE, row.names = NULL)
  names(at) <- c("Term", "Df", "Sum Sq", "Mean Sq", "F", "p-value")
  at$Term <- gsub("`", "", at$Term)
  at_raw_p <- at[["p-value"]]
  at <- round_df(at, 4)
  at[["p-value"]] <- ifelse(is.na(at_raw_p), "", fmt_p(at_raw_p))
  at$F[is.na(at$F)] <- NA

  means <- lapply(factors, function(f) {
    tab <- group_summary(d[[response]], d[[f]])
    names(tab)[1] <- f
    tab
  })
  names(means) <- paste("Means by", factors)
  if (length(factors) == 2L) {
    cell <- interaction(d[factors], sep = " / ", drop = TRUE)
    tab <- group_summary(d[[response]], cell)
    names(tab)[1] <- paste(factors, collapse = " / ")
    means[["Cell means"]] <- tab
  }

  grp <- if (length(factors) == 1L) d[[factors]] else interaction(d[factors], drop = TRUE)
  assumptions <- list()
  bt <- tryCatch(stats::bartlett.test(d[[response]], grp), error = function(e) NULL)
  if (!is.null(bt)) assumptions[["Bartlett (equal variances)"]] <- bt
  res <- stats::residuals(fit)
  if (length(res) >= 3L && length(res) <= 5000L) {
    assumptions[["Shapiro-Wilk (normal residuals)"]] <- stats::shapiro.test(res)
  }
  assump_tab <- if (length(assumptions)) {
    data.frame(Check = names(assumptions),
               Statistic = round(vapply(assumptions, function(h) unname(h$statistic)[1], numeric(1)), 4),
               `p-value` = fmt_p(vapply(assumptions, function(h) h$p.value, numeric(1))),
               check.names = FALSE, row.names = NULL, stringsAsFactors = FALSE)
  }

  tukey <- NULL
  pairwise <- NULL
  if (posthoc && posthoc_method != "tukey") {
    pairwise <- tryCatch(do.call(rbind, lapply(factors, function(f) {
      pairwise_table(d[[response]], d[[f]], posthoc_method, adjust, term = f)
    })), error = function(e) NULL)
  }
  if (posthoc && posthoc_method == "tukey") {
    tk <- tryCatch(stats::TukeyHSD(fit, conf.level = 1 - alpha), error = function(e) NULL)
    if (!is.null(tk)) {
      tukey <- do.call(rbind, lapply(names(tk), function(term) {
        m <- tk[[term]]
        data.frame(Term = gsub("`", "", term), Comparison = rownames(m), Difference = m[, "diff"],
                   Lower = m[, "lwr"], Upper = m[, "upr"], `p adj` = m[, "p adj"],
                   check.names = FALSE, row.names = NULL, stringsAsFactors = FALSE)
      }))
    }
  }

  kruskal <- NULL
  if (length(factors) == 1L) {
    kruskal <- tryCatch(stats::kruskal.test(d[[response]] ~ d[[factors]]), error = function(e) NULL)
  }
  list(fit = fit, data = d, response = response, factors = factors, anova = at,
       p_first = at_raw_p[1], term_p = stats::setNames(at_raw_p, at$Term)[!is.na(at_raw_p)], means = means, assumptions = assump_tab, tukey = tukey,
       kruskal = kruskal, alpha = alpha, group = grp,
       pairwise = pairwise, posthoc_method = if (posthoc) posthoc_method else NULL,
       adjust = adjust)
}
