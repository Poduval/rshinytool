# ==== App shell: assets and app object ====

#' Folder with the bundled CSS/JS, served at `/studio`.
#' @noRd
studio_www <- function() {
  path <- system.file("stat-studio", "www", package = "statstudio")
  if (!nzchar(path)) stop("STATS Studio assets not found, try re-installing `statstudio`.", call. = FALSE)
  path
}

#' Build the STATS Studio Shiny app object.
#' @return A `shiny.appobj`.
#' @noRd
studio_app <- function() {
  addResourcePath("studio", studio_www())
  shinyApp(
    ui = studio_ui(),
    server = studio_server,
    onStart = function() {
      old <- options(shiny.maxRequestSize = 50 * 1024^2)
      onStop(function() options(old))
    }
  )
}
