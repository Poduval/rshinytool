#' STATS Studio app classes
#'
#' `StudioApp` is the S7 base class describing one bundled Shiny app. Each
#' app lives in `inst/<app_dir>/app.R`. Concrete tools are subclasses with
#' defaults filled in, and are launched with [run_app()].
#'
#' @param title Human readable title of the tool.
#' @param app_dir Name of the directory under `inst/` holding `app.R`.
#'
#' @return An S7 object inheriting from `StudioApp`.
#' @export
#' @examples
#' StudioApp(title = "Demo", app_dir = "stat-studio")
#' StatStudioApp()
StudioApp <- new_class(
  "StudioApp",
  properties = list(
    title = class_character,
    app_dir = class_character
  ),
  validator = function(self) {
    if (length(self@title) != 1L || is.na(self@title)) {
      "@title must be a single string"
    } else if (length(self@app_dir) != 1L || is.na(self@app_dir) ||
               !nzchar(self@app_dir)) {
      "@app_dir must be a single non-empty string"
    }
  }
)

#' @rdname StudioApp
#' @export
StatStudioApp <- new_class(
  "StatStudioApp",
  parent = StudioApp,
  constructor = function() {
    new_object(StudioApp(title = "STATS Studio", app_dir = "stat-studio"))
  }
)

#' Run a STATS Studio app
#'
#' Generic that launches the Shiny app described by a [StudioApp] object.
#'
#' @param tool A [StudioApp] object.
#' @param ... Passed on to methods.
#'
#' @return Called for its side effect of running the app; returns `NULL`
#'   invisibly when the app stops.
#' @export
#' @examples
#' if (interactive()) {
#'   run_app(StatStudioApp())
#' }
run_app <- new_generic("run_app", "tool")

method(run_app, StudioApp) <- function(tool, ...) {
  path <- system.file(tool@app_dir, package = "statstudio")
  if (!nzchar(path)) {
    stop("App '", tool@app_dir, "' not found, try re-installing `statstudio`.",
         call. = FALSE)
  }
  runApp(path, display.mode = "normal")
  invisible(NULL)
}

method(format, StudioApp) <- function(x, ...) {
  paste0("<", class(x)[[1L]], "> ", x@title, " [inst/", x@app_dir, "]")
}

method(print, StudioApp) <- function(x, ...) {
  cat(format(x), "\n", sep = "")
  invisible(x)
}
