# ==== Role validation (shared by UI and engines) ====

#' Check the variables assigned to the wizard's role slots.
#'
#' @param analysis An `Analysis`.
#' @param roles Named list of character vectors (slot name -> variables).
#' @param data Data frame.
#' @return Character vector of problems; `character(0)` when all is well.
#' @noRd
validate_roles <- function(analysis, roles, data) {
  problems <- character()
  for (spec in analysis@roles) {
    vars <- as.character(roles[[spec@name]])
    label <- spec@label
    if (length(vars) == 0L) {
      if (spec@required) problems <- c(problems, sprintf("Add a variable to \"%s\".", label))
      next
    }
    if (!spec@multiple && length(vars) > 1L) {
      problems <- c(problems, sprintf("\"%s\" takes a single variable.", label))
    }
    missing_cols <- setdiff(vars, names(data))
    if (length(missing_cols)) {
      problems <- c(problems, sprintf("Variable not in the data: %s.",
                                      paste(missing_cols, collapse = ", ")))
      next
    }
    if (spec@accepts != "any") {
      bad <- vars[vapply(data[vars], detect_type, character(1)) != spec@accepts]
      if (length(bad)) {
        problems <- c(problems, sprintf("\"%s\" needs %s variables, not: %s.",
                                        label, spec@accepts,
                                        paste(bad, collapse = ", ")))
      }
    }
  }
  problems
}

#' Pull one role out of a roles list as a character vector.
#' @noRd
role_vars <- function(roles, name) as.character(roles[[name]])
