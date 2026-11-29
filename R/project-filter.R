# ==== Project: row filters ====
# A chapter's subset ("males only") is stored as a structured `Filter`, never
# as R code, so it can be built in the UI, printed in reports in plain words,
# saved as JSON and checked against the data.

# Operators and how they are shown to users.
.filter_ops <- c("==", "!=", "<", "<=", ">", ">=", "in", "not_in", "is_na", "not_na")
.filter_ops_ordered <- c("<", "<=", ">", ">=")
.filter_ops_no_value <- c("is_na", "not_na")

#' One filter condition (internal)
#'
#' @param column Column name.
#' @param op One of `.filter_ops`.
#' @param value Atomic vector; ignored by `is_na` / `not_na`, several values
#'   for `in` / `not_in`, a single value otherwise.
#' @noRd
FilterCondition <- new_class(
  "FilterCondition",
  properties = list(
    column = class_character,
    op = class_character,
    value = class_any
  ),
  constructor = function(column, op = "==", value = NULL) {
    new_object(S7_object(), column = column, op = match.arg(op, .filter_ops),
               value = value)
  },
  validator = function(self) {
    if (length(self@column) != 1L || is.na(self@column) || !nzchar(self@column)) {
      "@column must be a single column name"
    } else if (!is.null(self@value) && !is.atomic(self@value)) {
      "@value must be an atomic vector"
    }
  }
)

#' A set of conditions combined with AND or OR (internal)
#'
#' An empty filter keeps every row.
#' @noRd
Filter <- new_class(
  "Filter",
  properties = list(
    conditions = class_list,
    combine = class_character
  ),
  constructor = function(conditions = list(), combine = "and") {
    new_object(S7_object(), conditions = conditions,
               combine = match.arg(combine, c("and", "or")))
  },
  validator = function(self) {
    if (!all(vapply(self@conditions, S7::S7_inherits, logical(1), FilterCondition))) {
      "@conditions must all be FilterCondition objects"
    }
  }
)

#' Problems that stop a filter from being applied to `df`.
#' @return Character vector; `character(0)` when the filter is usable.
#' @noRd
filter_problems <- function(filter, df) {
  problems <- character()
  for (cond in filter@conditions) {
    col <- cond@column
    if (!col %in% names(df)) {
      problems <- c(problems, sprintf("Filter variable not in the data: %s.", col))
      next
    }
    if (cond@op %in% .filter_ops_no_value) next
    if (length(cond@value) == 0L || anyNA(cond@value)) {
      problems <- c(problems, sprintf("Give a value for the filter on \"%s\".", col))
      next
    }
    numeric_needed <- cond@op %in% .filter_ops_ordered ||
      (is.numeric(df[[col]]) && !is.factor(df[[col]]))
    if (numeric_needed) {
      if (!is.numeric(df[[col]]) || is.factor(df[[col]])) {
        problems <- c(problems, sprintf("\"%s\" must be numeric to filter with %s.",
                                        col, cond@op))
      } else if (anyNA(suppressWarnings(as.numeric(cond@value)))) {
        problems <- c(problems, sprintf("The filter value for \"%s\" must be a number.", col))
      }
    }
    if (cond@op %in% .filter_ops_ordered && length(cond@value) != 1L) {
      problems <- c(problems, sprintf("Filtering \"%s\" with %s takes a single value.",
                                      col, cond@op))
    }
  }
  problems
}

# Logical vector for one condition; NA (unknown) counts as not matching.
condition_mask <- function(df, cond) {
  x <- df[[cond@column]]
  v <- cond@value
  numeric_col <- is.numeric(x) && !is.factor(x)
  if (numeric_col) v <- suppressWarnings(as.numeric(v)) else v <- as.character(v)
  if (!numeric_col) x <- as.character(x)
  mask <- switch(cond@op,
    "==" = x == v[[1L]],
    "!=" = x != v[[1L]],
    "<" = x < v[[1L]],
    "<=" = x <= v[[1L]],
    ">" = x > v[[1L]],
    ">=" = x >= v[[1L]],
    "in" = x %in% v,
    "not_in" = !(x %in% v),
    "is_na" = is.na(x),
    "not_na" = !is.na(x)
  )
  mask & !is.na(mask)
}

#' Rows of `df` that satisfy the filter (logical vector).
#' @noRd
filter_mask <- function(df, filter) {
  if (!length(filter@conditions)) return(rep(TRUE, nrow(df)))
  masks <- lapply(filter@conditions, condition_mask, df = df)
  Reduce(if (filter@combine == "and") `&` else `|`, masks)
}

#' Apply a filter and drop factor levels the subset no longer has.
#' @noRd
apply_filter <- function(df, filter) {
  problems <- filter_problems(filter, df)
  if (length(problems)) stop(problems[[1L]], call. = FALSE)
  out <- df[filter_mask(df, filter), , drop = FALSE]
  out[] <- lapply(out, function(x) if (is.factor(x)) droplevels(x) else x)
  rownames(out) <- NULL
  out
}

#' Plain-language description, used in the UI and in reports.
#' @noRd
describe_filter <- function(filter) {
  if (!length(filter@conditions)) return("No filter")
  one <- function(cond) {
    v <- paste(cond@value, collapse = ", ")
    switch(cond@op,
      "==" = sprintf("%s = %s", cond@column, v),
      "!=" = sprintf("%s \u2260 %s", cond@column, v),
      "<=" = sprintf("%s \u2264 %s", cond@column, v),
      ">=" = sprintf("%s \u2265 %s", cond@column, v),
      "in" = sprintf("%s in (%s)", cond@column, v),
      "not_in" = sprintf("%s not in (%s)", cond@column, v),
      "is_na" = sprintf("%s is missing", cond@column),
      "not_na" = sprintf("%s is not missing", cond@column),
      sprintf("%s %s %s", cond@column, cond@op, v)
    )
  }
  paste(vapply(filter@conditions, one, character(1)), collapse = paste0(" ", filter@combine, " "))
}

#' Plain-list form for saving and hashing.
#' @noRd
filter_to_list <- function(filter) {
  list(
    combine = filter@combine,
    conditions = lapply(filter@conditions, function(cond) {
      list(column = cond@column, op = cond@op, value = cond@value)
    })
  )
}

#' Inverse of `filter_to_list()`.
#' @noRd
filter_from_list <- function(x) {
  Filter(
    conditions = lapply(x$conditions, function(cond) {
      FilterCondition(cond$column, cond$op, cond$value)
    }),
    combine = x$combine %||% "and"
  )
}
