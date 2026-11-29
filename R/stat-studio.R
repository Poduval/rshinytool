#' @title STATS Studio
#' @description Interactive, no-code statistical workbench: upload a data
#'   set, inspect it, then run descriptives, hypothesis tests, ANOVA,
#'   correlation and regression, or k-means clustering with guided wizards.
#' @details Thin wrapper around `run_app(StatStudioApp())`.
#' @return Nothing
#' @export
#' @examples
#' if (interactive()) {
#'   statStudio()
#' }
statStudio <- function() {
  run_app(StatStudioApp())
}
