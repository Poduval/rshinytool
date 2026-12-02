# ==== Project: document model ====
# A project is one dataset plus an ordered list of chapters; chapters hold
# ordered items (analyses and notes). Objects are values: every `project_*`
# helper returns a modified copy, so the app can keep a project in one
# `reactiveVal` and tests need no Shiny. Items store the *spec* of an analysis
# (roles, options), never its result; see project-resolve.R.

#' One entry in a chapter (internal)
#'
#' @param id Assigned by the project (`"i1"`, `"i2"`, ...).
#' @param type `"analysis"` or `"note"`.
#' @param analysis_id Registry id, for `type = "analysis"`.
#' @param title Optional heading shown above the item in the report.
#' @param roles Named list: role name -> character vector of variables.
#' @param opts,popts Analysis and plot options, as given to `Analysis@run`
#'   and the plot functions (a seed, when an analysis has one, lives in `opts`).
#' @param text Free text, for `type = "note"`.
#' @noRd
Item <- new_class(
  "Item",
  properties = list(
    id = class_character,
    type = class_character,
    analysis_id = class_character,
    title = class_character,
    roles = class_list,
    opts = class_list,
    popts = class_list,
    text = class_character
  ),
  constructor = function(type = "analysis", analysis_id = character(), title = "",
                         roles = list(), opts = list(), popts = list(),
                         text = "", id = "") {
    new_object(S7_object(), id = id, type = match.arg(type, c("analysis", "note")),
               analysis_id = analysis_id, title = title, roles = roles,
               opts = opts, popts = popts, text = text)
  },
  validator = function(self) {
    if (self@type == "analysis" && length(self@analysis_id) != 1L) {
      "an analysis item needs a single @analysis_id"
    }
  }
)

#' A titled group of items sharing one row filter (internal)
#' @noRd
Chapter <- new_class(
  "Chapter",
  properties = list(
    id = class_character,
    title = class_character,
    filter = Filter,
    items = class_list
  ),
  constructor = function(title = "Untitled chapter", filter = Filter(),
                         items = list(), id = "") {
    new_object(S7_object(), id = id, title = title, filter = filter, items = items)
  },
  validator = function(self) {
    if (!all(vapply(self@items, S7::S7_inherits, logical(1), Item))) {
      "@items must all be Item objects"
    }
  }
)

#' The project document (internal)
#'
#' @param data The dataset as imported (untyped); fixed for the project's life.
#' @param overrides Column type overrides, as in `apply_types()`.
#' @param data_hash Content hash of `data`, part of every result's cache key.
#' @param steps Ordered `PrepStep`s (project-prep.R), run before any chapter filter.
#' @param intro,closing Markdown shown before the first chapter and after the
#'   last one in the report (empty for none).
#' @param counter Last number handed out by `project_next_id()`.
#' @noRd
Project <- new_class(
  "Project",
  properties = list(
    name = class_character,
    data = S7::class_data.frame,
    data_name = class_character,
    overrides = class_character,
    data_hash = class_character,
    chapters = class_list,
    steps = class_list,
    intro = class_character,
    closing = class_character,
    counter = S7::class_integer,
    schema_version = S7::class_integer
  ),
  constructor = function(data, name = "Untitled project", data_name = "data",
                         overrides = character()) {
    new_object(S7_object(), name = name, data = data, data_name = data_name,
               overrides = overrides, data_hash = hash_data(data),
               chapters = list(), steps = list(), intro = "", closing = "", counter = 0L,
               schema_version = .project_schema_version)
  },
  validator = function(self) {
    if (!all(vapply(self@chapters, S7::S7_inherits, logical(1), Chapter))) {
      "@chapters must all be Chapter objects"
    }
  }
)

# ---- ids ----------------------------------------------------------------

# Deterministic ids ("c1", "i2", ...) from one counter, so they are testable
# and never touch the RNG. Returns the id and the project with the counter bumped.
project_next_id <- function(project, prefix) {
  project@counter <- project@counter + 1L
  list(id = paste0(prefix, project@counter), project = project)
}

# ---- lookup -------------------------------------------------------------

chapter_index <- function(project, chapter_id) {
  idx <- which(vapply(project@chapters, function(ch) ch@id, character(1)) == chapter_id)
  if (!length(idx)) stop(sprintf("No chapter \"%s\" in the project.", chapter_id), call. = FALSE)
  idx[[1L]]
}

project_get_chapter <- function(project, chapter_id) {
  project@chapters[[chapter_index(project, chapter_id)]]
}

item_index <- function(chapter, item_id) {
  idx <- which(vapply(chapter@items, function(it) it@id, character(1)) == item_id)
  if (!length(idx)) stop(sprintf("No item \"%s\" in chapter \"%s\".", item_id, chapter@id), call. = FALSE)
  idx[[1L]]
}

project_get_item <- function(project, chapter_id, item_id) {
  ch <- project_get_chapter(project, chapter_id)
  ch@items[[item_index(ch, item_id)]]
}

# ---- edits (each returns the modified project) --------------------------

project_add_chapter <- function(project, title = "Untitled chapter", filter = Filter()) {
  nxt <- project_next_id(project, "c")
  project <- nxt$project
  project@chapters <- c(project@chapters, list(Chapter(title, filter, id = nxt$id)))
  project
}

project_add_item <- function(project, chapter_id, item, after = NULL) {
  idx <- chapter_index(project, chapter_id)
  nxt <- project_next_id(project, "i")
  project <- nxt$project
  item@id <- nxt$id
  ch <- project@chapters[[idx]]
  # `after`: NULL appends, 0 puts the item first, an item id inserts after it
  at <- if (is.null(after)) length(ch@items) else if (identical(as.character(after), "0")) 0L else item_index(ch, after)
  ch@items <- append(ch@items, list(item), after = at)
  project@chapters[[idx]] <- ch
  project
}

#' Set the project's `"name"`, `"intro"` or `"closing"` text.
#' @noRd
project_set_text <- function(project, what, value) {
  what <- match.arg(what, c("name", "intro", "closing"))
  S7::prop(project, what) <- as.character(value)
  project
}

#' Change fields of an item, e.g. `project_update_item(p, "c1", "i2", roles = ...)`.
#' @noRd
project_update_item <- function(project, chapter_id, item_id, ...) {
  idx <- chapter_index(project, chapter_id)
  ch <- project@chapters[[idx]]
  j <- item_index(ch, item_id)
  item <- ch@items[[j]]
  changes <- list(...)
  allowed <- c("title", "roles", "opts", "popts", "text")
  bad <- setdiff(names(changes), allowed)
  if (length(bad)) stop(sprintf("Cannot change: %s.", paste(bad, collapse = ", ")), call. = FALSE)
  for (nm in names(changes)) S7::prop(item, nm) <- changes[[nm]]
  ch@items[[j]] <- item
  project@chapters[[idx]] <- ch
  project
}

project_set_chapter <- function(project, chapter_id, title = NULL, filter = NULL) {
  idx <- chapter_index(project, chapter_id)
  ch <- project@chapters[[idx]]
  if (!is.null(title)) ch@title <- title
  if (!is.null(filter)) ch@filter <- filter
  project@chapters[[idx]] <- ch
  project
}

project_remove_item <- function(project, chapter_id, item_id) {
  idx <- chapter_index(project, chapter_id)
  ch <- project@chapters[[idx]]
  ch@items <- ch@items[-item_index(ch, item_id)]
  project@chapters[[idx]] <- ch
  project
}

project_remove_chapter <- function(project, chapter_id) {
  project@chapters <- project@chapters[-chapter_index(project, chapter_id)]
  project
}

# Move element `idx` of a list by `by` places; no change at the ends.
move_element <- function(x, idx, by) {
  to <- idx + as.integer(by)
  if (to < 1L || to > length(x)) return(x)
  order <- seq_along(x)
  order[c(idx, to)] <- order[c(to, idx)]
  x[order]
}

#' Move an item up (`by = -1`) or down (`by = 1`) within its chapter.
#' @noRd
project_move_item <- function(project, chapter_id, item_id, by) {
  idx <- chapter_index(project, chapter_id)
  ch <- project@chapters[[idx]]
  ch@items <- move_element(ch@items, item_index(ch, item_id), by)
  project@chapters[[idx]] <- ch
  project
}

#' Move an item to the end of another chapter, keeping its id.
#'
#' A moved analysis is computed on the target chapter's rows, so its result
#' changes if the two chapters have different filters. Moving to the chapter
#' the item is already in changes nothing.
#' @noRd
project_move_item_to_chapter <- function(project, chapter_id, item_id, to_chapter_id) {
  from <- chapter_index(project, chapter_id)
  to <- chapter_index(project, to_chapter_id)
  item <- project_get_item(project, chapter_id, item_id)
  if (from == to) return(project)
  project@chapters[[from]]@items <- project@chapters[[from]]@items[-item_index(project@chapters[[from]], item_id)]
  project@chapters[[to]]@items <- c(project@chapters[[to]]@items, list(item))
  project
}

#' Move a chapter up (`by = -1`) or down (`by = 1`).
#' @noRd
project_move_chapter <- function(project, chapter_id, by) {
  project@chapters <- move_element(project@chapters, chapter_index(project, chapter_id), by)
  project
}

#' Put the chapters in the order of `ids` (all chapter ids, each once). Used by
#' drag-and-drop; anything that is not a permutation of the current ids is refused.
#' @noRd
project_reorder_chapters <- function(project, ids) {
  have <- vapply(project@chapters, function(ch) ch@id, character(1))
  ids <- as.character(ids)
  if (!setequal(ids, have) || anyDuplicated(ids)) {
    stop("The new chapter order must list every chapter exactly once.", call. = FALSE)
  }
  project@chapters <- project@chapters[match(ids, have)]
  project
}

#' Copy a chapter (with fresh ids) right after the original. Change the
#' copy's filter afterwards to compare subsets side by side.
#' @noRd
project_duplicate_chapter <- function(project, chapter_id, title = NULL) {
  idx <- chapter_index(project, chapter_id)
  src <- project@chapters[[idx]]
  nxt <- project_next_id(project, "c")
  project <- nxt$project
  copy <- src
  copy@id <- nxt$id
  copy@title <- title %||% paste(src@title, "(copy)")
  for (j in seq_along(copy@items)) {
    nxt <- project_next_id(project, "i")
    project <- nxt$project
    copy@items[[j]]@id <- nxt$id
  }
  project@chapters <- append(project@chapters, list(copy), after = idx)
  project
}

# ---- hashing ------------------------------------------------------------

# md5 of text lines. Built from text (not serialize()) so the hash does not
# depend on the R version that wrote it.
hash_text <- function(lines) {
  f <- tempfile()
  on.exit(unlink(f))
  writeLines(enc2utf8(as.character(lines)), f, useBytes = TRUE)
  unname(tools::md5sum(f))
}

#' Content hash of a data frame (names, classes and values).
#' @noRd
hash_data <- function(df) {
  hash_text(c(names(df), vapply(df, function(x) class(x)[[1L]], character(1)),
              unlist(lapply(df, as.character), use.names = FALSE)))
}

#' Content hash of a plain R value such as an item spec.
#' @noRd
hash_object <- function(x) {
  hash_text(deparse(x, control = c("keepNA", "keepInteger", "niceNames", "showAttributes")))
}
