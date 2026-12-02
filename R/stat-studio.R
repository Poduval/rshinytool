#' @title STATS Studio
#' @description Interactive, no-code statistical workbench: upload a data
#'   set, inspect it, then run descriptives, hypothesis tests, ANOVA,
#'   correlation and regression, or k-means clustering with guided wizards.
#' @details Thin wrapper around `run_app(StatStudioApp())`.
#'
#'   Projects are autosaved while you work, to the folder
#'   `tools::R_user_dir("statstudio", "data")`. Saved projects can be deleted
#'   from the project list in the app. Use
#'   `options(statstudio.workspace = "path")` to save them elsewhere, or
#'   `options(statstudio.workspace = FALSE)` to turn autosave off. Set the
#'   option before calling `statStudio()`.
#' @return Nothing
#' @export
#' @examples
#' if (interactive()) {
#'   statStudio()
#' }
statStudio <- function() {
  run_app(StatStudioApp())
}
