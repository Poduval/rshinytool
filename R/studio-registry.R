# ==== Analysis registry ====
# The single list of analyses; classes are in studio-contract.R.

#' All analyses shown in the app, in display order.
#'
#' To add an analysis create `calc-*.R`, `plot-*.R`, `analysis-*.R` and add
#' its constructor here. Nothing else needs to change.
#' @return A list of `Analysis` objects.
#' @noRd
analysis_registry <- function() {
  list(
    analysis_descriptives(),
    analysis_tests(),
    analysis_anova(),
    analysis_regression(),
    analysis_clustering(),
    analysis_visualisation()
  )
}

get_analysis <- function(id) {
  for (a in analysis_registry()) if (a@id == id) return(a)
  NULL
}
