# ==== Multiple-comparison helpers: p-value adjustment and pairwise tables ====

adjust_choices <- c(
  "Holm (recommended)" = "holm",
  "Bonferroni" = "bonferroni",
  "Benjamini-Hochberg (false discovery rate)" = "BH",
  "Benjamini-Yekutieli (false discovery rate)" = "BY",
  "Hochberg" = "hochberg",
  "None (unadjusted)" = "none"
)

#' Readable name of a `stats::p.adjust` method.
#' @noRd
adjust_label <- function(method) {
  switch(method,
    holm = "Holm", bonferroni = "Bonferroni", hochberg = "Hochberg",
    BH = "Benjamini-Hochberg", BY = "Benjamini-Yekutieli", none = "no adjustment",
    method)
}

#' Short note on what an adjustment controls (for methods text and notes).
#' @noRd
adjust_controls <- function(method) {
  if (method %in% c("BH", "BY")) "the false discovery rate"
  else if (method == "none") "nothing (p-values are unadjusted)"
  else "the family-wise error rate"
}

#' Validate an adjustment method name (falls back to Holm).
#' @noRd
adjust_method <- function(x) {
  if (length(x) == 1L && x %in% stats::p.adjust.methods) x else "holm"
}

#' All pairwise group comparisons with adjusted p-values.
#'
#' Pairwise t-tests use the pooled standard deviation (as
#' `pairwise.t.test(pool.sd = TRUE)`); `"wilcox"` uses rank-sum tests. The
#' reported difference is the difference in group means (later level minus
#' earlier level, labelled like `TukeyHSD`).
#'
#' @param y Numeric vector, `g` grouping factor.
#' @param test `"t"` or `"wilcox"`.
#' @param adjust A `stats::p.adjust` method.
#' @param term Label for the `Term` column.
#' @return Data frame: Term, Comparison, Difference, `p raw`, `p adj`.
#' @noRd
pairwise_table <- function(y, g, test = c("t", "wilcox"), adjust = "holm", term = "") {
  test <- match.arg(test)
  g <- droplevels(as.factor(g))
  ok <- !is.na(y) & !is.na(g)
  y <- y[ok]; g <- droplevels(g[ok])
  if (nlevels(g) < 2L) stop("Pairwise comparisons need at least 2 groups.", call. = FALSE)
  pw <- suppressWarnings(
    if (test == "t") stats::pairwise.t.test(y, g, p.adjust.method = "none", pool.sd = TRUE)
    else stats::pairwise.wilcox.test(y, g, p.adjust.method = "none"))
  m <- pw$p.value
  means <- tapply(y, g, mean)
  rows <- which(!is.na(m), arr.ind = TRUE)
  rows <- rows[order(rows[, "col"], rows[, "row"]), , drop = FALSE]
  lo <- colnames(m)[rows[, "col"]]
  hi <- rownames(m)[rows[, "row"]]
  raw <- m[rows]
  data.frame(Term = term, Comparison = paste(hi, lo, sep = "-"),
             Difference = unname(means[hi] - means[lo]),
             `p raw` = raw, `p adj` = stats::p.adjust(raw, method = adjust),
             check.names = FALSE, row.names = NULL, stringsAsFactors = FALSE)
}
