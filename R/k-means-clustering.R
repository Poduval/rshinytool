#' @title Iris k-means clustering
#' @description Interactive k-means clustering of the iris data.
#' @details Thin wrapper around `run_app(KmeansTool())`.
#' @return Nothing
#' @export
#' @examples
#' if (interactive()) {
#'   kmeansClustering()
#' }
kmeansClustering <- function() {
  run_app(KmeansTool())
}
