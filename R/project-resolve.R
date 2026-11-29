# ==== Project: resolving an item to a result ====
# Effective data for an item:
#   project data -> type overrides -> prep steps (project-prep.R) -> type
#   overrides (for the new columns) -> chapter filter.

#' The data after the preparation steps, before the final typing.
#' @return List: `data`, `problems` (skipped steps).
#' @noRd
project_prepared <- function(project) {
  apply_steps(apply_types(project@data, project@overrides), project@steps)
}

#' The project's typed data frame (before any chapter filter).
#' @noRd
project_data <- function(project) {
  apply_types(project_prepared(project)$data, project@overrides)
}

#' Data for one chapter after its filter.
#' @param base Typed data, to avoid recomputing it for every item.
#' @return List: `data` (NULL when the filter cannot be applied), `n_total`,
#'   `n_kept`, `problems`, `description`.
#' @noRd
chapter_data <- function(project, chapter, base = project_data(project)) {
  out <- list(data = NULL, n_total = nrow(base), n_kept = 0L, problems = character(),
              description = describe_filter(chapter@filter))
  out$problems <- filter_problems(chapter@filter, base)
  if (length(out$problems)) return(out)
  out$data <- apply_filter(base, chapter@filter)
  out$n_kept <- nrow(out$data)
  out
}

#' A cache for resolved results; pass it to `resolve_item()`.
#' @noRd
new_result_cache <- function() new.env(parent = emptyenv())

#' Cache key of an item: changes whenever its spec, the chapter filter, the
#' type overrides or the data change. In-session only (not a file format).
#' @noRd
item_key <- function(project, chapter, item) {
  hash_object(list(
    analysis = item@analysis_id, roles = item@roles, opts = item@opts,
    filter = filter_to_list(chapter@filter),
    overrides = as.list(project@overrides), steps = steps_to_list(project@steps),
    data = project@data_hash
  ))
}

#' Resolve one item to a displayable state.
#'
#' Never throws: problems come back as a `status` the UI can show.
#' `status` is one of `"ok"`, `"note"`, `"incomplete"` (roles missing or
#' invalid), `"filter_error"`, `"empty"` (filter leaves no rows) or `"error"`.
#' @return List with `status`, `key`, `result` (an `AnalysisResult`, when
#'   ok), `problems`, `n_total`, `n_kept`, `filter_text`.
#' @noRd
resolve_item <- function(project, chapter_id, item_id, cache = NULL,
                         base = project_data(project)) {
  chapter <- project_get_chapter(project, chapter_id)
  item <- chapter@items[[item_index(chapter, item_id)]]
  out <- list(status = "ok", key = NA_character_, result = NULL, problems = character(),
              n_total = nrow(base), n_kept = NA_integer_,
              filter_text = describe_filter(chapter@filter))
  if (item@type == "note") {
    out$status <- "note"
    return(out)
  }

  analysis <- get_analysis(item@analysis_id)
  if (is.null(analysis)) {
    out$status <- "error"
    out$problems <- sprintf("Unknown analysis \"%s\".", item@analysis_id)
    return(out)
  }

  cd <- chapter_data(project, chapter, base)
  out$n_kept <- cd$n_kept
  if (length(cd$problems)) {
    out$status <- "filter_error"
    out$problems <- cd$problems
    return(out)
  }
  if (cd$n_kept == 0L) {
    out$status <- "empty"
    out$problems <- "The chapter filter leaves no rows."
    return(out)
  }
  problems <- validate_roles(analysis, item@roles, cd$data)
  if (length(problems)) {
    out$status <- "incomplete"
    out$problems <- problems
    return(out)
  }

  out$key <- item_key(project, chapter, item)
  if (!is.null(cache) && exists(out$key, envir = cache, inherits = FALSE)) {
    out$result <- get(out$key, envir = cache, inherits = FALSE)
    return(out)
  }
  run <- tryCatch(analysis@run(cd$data, item@roles, item@opts),
                  error = function(e) e)
  if (inherits(run, "error")) {
    out$status <- "error"
    out$problems <- conditionMessage(run)
    return(out)
  }
  out$result <- run
  if (!is.null(cache)) assign(out$key, run, envir = cache)
  out
}
