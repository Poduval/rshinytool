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
       steps = length(project@steps),
       bytes = as.numeric(utils::object.size(project@data)),
       data_hash = project@data_hash,
       by_type = analysis_counts(items[types == "analysis"]))
}

# Named list: analysis id -> number of saved analyses of that kind.
analysis_counts <- function(items) {
  ids <- vapply(items, function(it) it@analysis_id, character(1))
  if (!length(ids)) return(list())
  lapply(split(ids, ids), length)
}

#' One dashboard row from a summary (as read from JSON or built in memory).
#' @return A one-row data frame; `by_type` is a list column.
#' @noRd
summary_row <- function(m) {
  num <- function(x) as.integer(x %||% 0L)
  out <- data.frame(id = m$id, name = as.character(m$name %||% m$id),
                    data_name = as.character(m$data_name %||% ""),
                    rows = num(m$rows), cols = num(m$cols), chapters = num(m$chapters),
                    analyses = num(m$analyses), notes = num(m$notes), steps = num(m$steps),
                    bytes = as.numeric(m$bytes %||% NA_real_),
                    data_hash = as.character(m$data_hash %||% ""),
                    saved_at = as.character(m$saved_at %||% ""), stringsAsFactors = FALSE)
  out$by_type <- list(as.list(m$by_type))
  out
}

write_summary <- function(meta, path) {
  writeLines(as.character(jsonlite::toJSON(meta, auto_unbox = TRUE)), path, useBytes = TRUE)
}

# Summaries written by earlier versions lack data size, analysis types or hash.
# Load such a project once and complete the summary, keeping `saved_at` so the
# list order does not change. A project that cannot be read is left as it is.
complete_summary <- function(m, dir) {
  if (!is.null(m$bytes) && !is.null(m$data_hash)) return(m)
  tryCatch({
    p <- suppressWarnings(load_project(workspace_path(m$id, dir = dir)))
    meta <- c(list(id = m$id, saved_at = m$saved_at), project_summary(p))
    try(write_summary(meta, workspace_path(m$id, "json", dir)), silent = TRUE)
    meta
  }, error = function(e) m)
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
  write_summary(meta, workspace_path(id, "json", dir))
  invisible(path)
}

#' List the projects in the workspace, most recently saved first.
#' @return A data frame (id, name, data_name, rows, cols, chapters, analyses,
#'   notes, steps, bytes, data_hash, saved_at, by_type); zero rows when there
#'   are none.
#' @noRd
workspace_list <- function(dir = workspace_dir(create = FALSE)) {
  empty <- summary_row(list(id = "x"))[0L, ]
  if (is.null(dir)) return(empty)
  files <- list.files(dir, pattern = "\\.json$", full.names = TRUE)
  rows <- lapply(files, function(f) {
    m <- tryCatch(jsonlite::fromJSON(f, simplifyVector = FALSE), error = function(e) NULL)
    if (!is.list(m) || !valid_project_id(m$id) ||
        !file.exists(workspace_path(m$id, dir = dir))) return(NULL)
    summary_row(complete_summary(m, dir))
  })
  rows <- base::Filter(Negate(is.null), rows)
  if (!length(rows)) return(empty)
  out <- do.call(rbind, rows)
  out[order(out$saved_at, decreasing = TRUE), , drop = FALSE]
}

# Sort choices of the dashboard (label = value).
workspace_sorts <- c("Recently saved" = "recent", "Name" = "name",
                     "Data size" = "size", "Most analyses" = "analyses")

#' Search (project and data name, ignoring case) and sort the project list.
#' @noRd
workspace_filter <- function(d, query = "", sort = "recent") {
  q <- tolower(trimws(query %||% ""))
  if (nzchar(q)) {
    hit <- grepl(q, tolower(d$name), fixed = TRUE) | grepl(q, tolower(d$data_name), fixed = TRUE)
    d <- d[hit, , drop = FALSE]
  }
  o <- switch(sort %||% "recent",
              name = order(tolower(d$name)),
              size = order(d$bytes, decreasing = TRUE),
              analyses = order(d$analyses, decreasing = TRUE),
              order(d$saved_at, decreasing = TRUE))
  d[o, , drop = FALSE]
}

#' The distinct data sets behind the saved projects. Projects with the same
#' data count once; the facts come from the most recently saved one.
#' @param d Result of `workspace_list()`.
#' @return A data frame: data_name, rows, cols, bytes, data_hash, id (that
#'   project), and list columns `project_ids` and `project_names`.
#' @noRd
workspace_datasets <- function(d, query = "") {
  key <- ifelse(nzchar(d$data_hash), d$data_hash, d$id)   # unreadable: its own entry
  groups <- split(seq_len(nrow(d)), factor(key, levels = unique(key)))
  first <- vapply(groups, function(i) i[[1L]], integer(1))
  out <- d[first, c("data_name", "rows", "cols", "bytes", "data_hash", "id"), drop = FALSE]
  out$project_ids <- unname(lapply(groups, function(i) d$id[i]))
  out$project_names <- unname(lapply(groups, function(i) d$name[i]))
  q <- tolower(trimws(query %||% ""))
  if (nzchar(q)) {
    hay <- tolower(paste(out$data_name, vapply(out$project_names, paste, character(1), collapse = " ")))
    out <- out[grepl(q, hay, fixed = TRUE), , drop = FALSE]
  }
  out
}

#' Totals over all listed projects.
#' @return List: projects, bytes, rows, analyses, steps, chapters, notes, and
#'   `by_type` (named integer vector, most used first).
#' @noRd
workspace_totals <- function(d) {
  counts <- unlist(unname(d$by_type))
  by_type <- if (length(counts)) {
    sort(vapply(split(as.integer(counts), names(counts)), sum, integer(1)), decreasing = TRUE)
  } else integer()
  list(projects = nrow(d), bytes = sum(d$bytes, na.rm = TRUE), rows = sum(d$rows),
       analyses = sum(d$analyses), steps = sum(d$steps), chapters = sum(d$chapters),
       notes = sum(d$notes), by_type = by_type)
}

#' "950 B", "7.2 kB", "1.4 MB"; a dash when unknown.
#' @noRd
format_bytes <- function(x) {
  if (length(x) != 1L || is.na(x)) return("\u2014")
  units <- c("B", "kB", "MB", "GB")
  i <- if (x < 1000) 1L else min(length(units), floor(log10(x) / 3) + 1L)
  if (i == 1L) sprintf("%.0f B", x) else sprintf("%.1f %s", x / 1000^(i - 1L), units[[i]])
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
