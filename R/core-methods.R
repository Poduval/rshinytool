# ==== Methods text helpers ====
# Analyses describe what they actually did (`AnalysisResult@methods`), built
# from the fitted objects and options of the run, so the wording cannot drift
# from the numbers. Used by the results view and the report's methods section.

#' "a", "a and b", "a, b, and c".
#' @noRd
methods_and <- function(x) {
  x <- as.character(x)
  n <- length(x)
  if (n <= 1L) return(paste(x, collapse = ""))
  if (n == 2L) return(paste(x, collapse = " and "))
  paste0(paste(x[-n], collapse = ", "), ", and ", x[[n]])
}

#' Wording of an `alternative` argument.
#' @noRd
methods_alt <- function(alternative) {
  switch(alternative, less = "one-sided (less)", greater = "one-sided (greater)", "two-sided")
}

#' Significance-level sentence.
#' @noRd
methods_alpha <- function(alpha) {
  sprintf("The significance level was set at \u03b1 = %s.", fmt_num(alpha))
}

#' "95% confidence intervals".
#' @noRd
methods_conf <- function(conf) sprintf("%s%% confidence intervals", fmt_num(100 * conf))

#' Singular or plural noun phrase: ("variable", 3) -> "variables".
#' @noRd
methods_plural <- function(word, n) if (n == 1L) word else paste0(word, "s")

#' Wording of the statistics selected in the descriptives wizard.
#' @noRd
.descriptive_phrases <- c(
  n = "the number of non-missing observations", missing = "the number of missing values",
  mean = "the mean", sd = "the standard deviation", se = "the standard error of the mean",
  min = "the minimum", q1 = "the first quartile", median = "the median",
  q3 = "the third quartile", max = "the maximum")
