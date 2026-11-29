# ==== Shared app state ====
# One state object per session, created in studio_server() and passed
# explicitly to modules. No global variables.

#' @return List with `rv` (reactiveValues: raw, name, overrides, view),
#'   `data` (reactive: typed data frame), and helpers.
#' @noRd
studio_state <- function() {
  rv <- reactiveValues(raw = NULL, name = NULL, overrides = character(),
                       view = "landing")
  data <- reactive({
    req(rv$raw)
    apply_types(rv$raw, rv$overrides)
  })
  list(
    rv = rv,
    data = data,
    has_data = function() !is.null(rv$raw),
    set_data = function(df, name, go = TRUE) {
      rv$raw <- df
      rv$name <- name
      rv$overrides <- character()
      if (go) rv$view <- "overview"
    },
    set_override = function(var, type) {
      ov <- rv$overrides
      ov[[var]] <- type
      rv$overrides <- ov
    },
    go = function(view) rv$view <- view
  )
}

#' Views the router accepts.
#' @noRd
studio_views <- function() {
  c("landing", "overview", "hub", paste0("wiz-", vapply(analysis_registry(), function(a) a@id, character(1))))
}
