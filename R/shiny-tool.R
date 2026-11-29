#' Shiny tool classes
#'
#' `ShinyTool` is the S7 base class describing one bundled Shiny app. Each
#' app lives in `inst/<app_dir>/app.R`. Concrete tools are subclasses with
#' defaults filled in, and are launched with [run_app()].
#'
#' @param title Human readable title of the tool.
#' @param app_dir Name of the directory under `inst/` holding `app.R`.
#'
#' @return An S7 object inheriting from `ShinyTool`.
#' @export
#' @examples
#' ShinyTool(title = "Demo", app_dir = "hello-world")
#' HelloWorldTool()
ShinyTool <- new_class(
  "ShinyTool",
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

#' @rdname ShinyTool
#' @export
HelloWorldTool <- new_class(
  "HelloWorldTool",
  parent = ShinyTool,
  constructor = function() {
    new_object(ShinyTool(title = "Hello world", app_dir = "hello-world"))
  }
)

#' @rdname ShinyTool
#' @export
KmeansTool <- new_class(
  "KmeansTool",
  parent = ShinyTool,
  constructor = function() {
    new_object(ShinyTool(title = "Iris k-means clustering",
                         app_dir = "k-means-clustering"))
  }
)

#' Run a Shiny tool
#'
#' Generic that launches the Shiny app described by a [ShinyTool] object.
#'
#' @param tool A [ShinyTool] object.
#' @param ... Passed on to methods.
#'
#' @return Called for its side effect of running the app; returns `NULL`
#'   invisibly when the app stops.
#' @export
#' @examples
#' if (interactive()) {
#'   run_app(HelloWorldTool())
#' }
run_app <- new_generic("run_app", "tool")

method(run_app, ShinyTool) <- function(tool, ...) {
  path <- system.file(tool@app_dir, package = "rshinytool")
  if (!nzchar(path)) {
    stop("App '", tool@app_dir, "' not found, try re-installing `rshinytool`.",
         call. = FALSE)
  }
  runApp(path, display.mode = "normal")
  invisible(NULL)
}

method(format, ShinyTool) <- function(x, ...) {
  paste0("<", class(x)[[1L]], "> ", x@title, " [inst/", x@app_dir, "]")
}

method(print, ShinyTool) <- function(x, ...) {
  cat(format(x), "\n", sep = "")
  invisible(x)
}
