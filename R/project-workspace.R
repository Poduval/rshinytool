# ==== Project: workspace (the folder of all projects) ====
# Every project is autosaved into one workspace folder as `<id>.ssproj`, next
# to a small `<id>.json` summary, so the dashboard can list many projects
# without loading their data. Pure R, no Shiny.
#
# The folder is `getOption("statstudio.workspace")`, by default the user data
# folder from `tools::R_user_dir()`. Set the option to `FALSE` to turn the
# workspace (and autosave) off.

workspace_dir <- function(create = TRUE) {
  dir <- getOption("statstudio.workspace", tools::R_user_dir("statstudio", "data"))
  if (isFALSE(dir) || is.null(dir) || length(dir) != 1L || is.na(dir)) return(NULL)
  if (create && !dir.exists(dir)) {
    ok <- tryCatch(dir.create(dir, recursive = TRUE, showWarnings = FALSE), error = function(e) FALSE)
    if (!ok && !dir.exists(dir)) return(NULL)
  }
  if (!dir.exists(dir)) return(NULL)
  dir
}

# A readable, unique, filename-safe id such as "iris-3f9a1c2b".
new_project_id <- function(name) {
  hex <- paste(sample(c(0:9, letters[1:6]), 8L, replace = TRUE), collapse = "")
  paste0(substr(slugify(name), 1L, 40L), "-", hex)
}

valid_project_id <- function(id) {
  is.character(id) && length(id) == 1L && !is.na(id) && grepl("^[a-z0-9][a-z0-9_-]*$", id)
}

workspace_path <- function(id, ext = "ssproj", dir = workspace_dir(create = FALSE)) {
  if (is.null(dir) || !valid_project_id(id)) return(NULL)
  file.path(dir, paste0(id, ".", ext))
}

#' What the dashboard shows about a project.
#' @noRd
project_summary <- function(project) {
  items <- unlist(lapply(project@chapters, function(ch) ch@items), recursive = FALSE)
  types <- vapply(items, function(it) it@type, character(1))
  list(name = project@name, data_name = project@data_name,
       rows = nrow(project@data), cols = ncol(project@data),
       chapters = length(project@chapters),
       analyses = sum(types == "analysis"), notes = sum(types != "analysis"),
       steps = length(project@steps))
}

#' Autosave a project into the workspace (project file + summary).
#' @return The project file path, invisibly; `NULL` when the workspace is off.
#' @noRd
workspace_save <- function(project, id, dir = workspace_dir()) {
  path <- workspace_path(id, dir = dir)
  if (is.null(path)) return(invisible(NULL))
  save_project(project, path)
  meta <- c(list(id = id, saved_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")),
            project_summary(project))
  writeLines(as.character(jsonlite::toJSON(meta, auto_unbox = TRUE)),
             workspace_path(id, "json", dir), useBytes = TRUE)
  invisible(path)
}

#' List the projects in the workspace, most recently saved first.
#' @return A data frame (id, name, data_name, rows, cols, chapters, analyses,
#'   notes, saved_at); zero rows when there are none.
#' @noRd
workspace_list <- function(dir = workspace_dir(create = FALSE)) {
  empty <- data.frame(id = character(), name = character(), data_name = character(),
                      rows = integer(), cols = integer(), chapters = integer(),
                      analyses = integer(), notes = integer(), saved_at = character(),
                      stringsAsFactors = FALSE)
  if (is.null(dir)) return(empty)
  files <- list.files(dir, pattern = "\\.json$", full.names = TRUE)
  rows <- lapply(files, function(f) {
    m <- tryCatch(jsonlite::fromJSON(f, simplifyVector = FALSE), error = function(e) NULL)
    if (!is.list(m) || !valid_project_id(m$id) ||
        !file.exists(workspace_path(m$id, dir = dir))) return(NULL)
    num <- function(x) as.integer(x %||% 0L)
    data.frame(id = m$id, name = as.character(m$name %||% m$id),
               data_name = as.character(m$data_name %||% ""),
               rows = num(m$rows), cols = num(m$cols), chapters = num(m$chapters),
               analyses = num(m$analyses), notes = num(m$notes),
               saved_at = as.character(m$saved_at %||% ""), stringsAsFactors = FALSE)
  })
  rows <- base::Filter(Negate(is.null), rows)
  if (!length(rows)) return(empty)
  out <- do.call(rbind, rows)
  out[order(out$saved_at, decreasing = TRUE), , drop = FALSE]
}

workspace_load <- function(id, dir = workspace_dir(create = FALSE)) {
  path <- workspace_path(id, dir = dir)
  if (is.null(path) || !file.exists(path)) stop("That project is no longer in the workspace.", call. = FALSE)
  load_project(path)
}

workspace_delete <- function(id, dir = workspace_dir(create = FALSE)) {
  paths <- c(workspace_path(id, dir = dir), workspace_path(id, "json", dir))
  if (!length(paths)) return(invisible(FALSE))
  invisible(all(unlink(paths) == 0L))
}

#' "just now", "5 minutes ago", "3 days ago" for an ISO time stamp.
#' @noRd
time_ago <- function(x, now = Sys.time()) {
  t <- tryCatch(as.POSIXct(x, format = "%Y-%m-%dT%H:%M:%S%z"), error = function(e) NA)
  if (length(t) != 1L || is.na(t)) return("earlier")
  secs <- max(0, as.numeric(difftime(now, t, units = "secs")))
  unit <- function(n, what) sprintf("%d %s%s ago", n, what, if (n == 1L) "" else "s")
  if (secs < 60) "just now"
  else if (secs < 3600) unit(as.integer(secs %/% 60), "minute")
  else if (secs < 86400) unit(as.integer(secs %/% 3600), "hour")
  else unit(as.integer(secs %/% 86400), "day")
}
