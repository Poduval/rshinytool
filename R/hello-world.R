#' @title Hello world application
#' @description Simplest shiny application available in shiny gallery.
#' @details Thin wrapper around `run_app(HelloWorldTool())`.
#' @return Nothing
#' @export
#' @examples
#' if (interactive()) {
#'   helloWorld()
#' }
helloWorld <- function() {
  run_app(HelloWorldTool())
}
