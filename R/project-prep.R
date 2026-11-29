# ==== Project: data preparation steps ====
# Ordered, structured steps that run on the imported data before any chapter
# filter: filter rows, add a calculated column, transform a column, group a
# number into bins, merge categories. Like filters they are stored as data
# (never as R code), described in plain words, saved in the project file and
# exported as base R by project-script.R. Pipeline:
#   project data -> type overrides -> prep steps -> type overrides -> chapter filter
# (see `project_data()` in project-resolve.R).

.prep_types <- c("filter", "columns", "compute", "transform", "bin", "merge")

# Transformations of one numeric column, as c(op = label).
.transform_fns <- c(
  log = "Natural log", log10 = "Log base 10", sqrt = "Square root",
  square = "Square", abs = "Absolute value", zscore = "Standardise (z-score)",
  center = "Centre on the mean", rank = "Rank", round = "Round")

.compute_ops <- c("+", "-", "*", "/")
.bin_methods <- c(width = "equal-width groups", quantile = "equal-count groups",
                  breaks = "your own cut points")

#' One data preparation step (internal)
#'
#' @param type One of `.prep_types`.
#' @param output Name of the column the step writes (unused by `filter`, `columns`).
#' @param params Named list, depends on `type`: `filter` holds a
#'   `filter_to_list()`; `columns` `mode` ("keep" or "drop") and `columns`; `compute` `left`, `op`, `right`, `right_is_column`;
#'   `transform` `column`, `fn`, `digits`; `bin` `column`, `method`, `n`,
#'   `breaks`; `merge` `column`, `from`, `to`.
#' @noRd
PrepStep <- new_class(
  "PrepStep",
  properties = list(type = class_character, output = class_character, params = class_list),
  constructor = function(type, output = "", params = list()) {
    new_object(S7_object(), type = match.arg(type, .prep_types), output = output,
               params = params)
  }
)

prep_filter <- function(filter) PrepStep("filter", params = filter_to_list(filter))
prep_columns <- function(columns, mode = "keep") {
  PrepStep("columns", params = list(mode = mode, columns = as.character(columns)))
}
prep_compute <- function(output, left, op, right, right_is_column = TRUE) {
  PrepStep("compute", output, list(left = left, op = op, right = right,
                                   right_is_column = right_is_column))
}
prep_transform <- function(output, column, fn, digits = 2L) {
  PrepStep("transform", output, list(column = column, fn = fn, digits = digits))
}
prep_bin <- function(output, column, method = "width", n = 3L, breaks = numeric()) {
  PrepStep("bin", output, list(column = column, method = method, n = n, breaks = breaks))
}
prep_merge <- function(output, column, from, to) {
  PrepStep("merge", output, list(column = column, from = from, to = to))
}

# ---- the calculations (the script export mirrors each one) -----------------

prep_transform_values <- function(x, fn, digits = 2L) {
  out <- suppressWarnings(switch(fn,
    log = log(x), log10 = log10(x), sqrt = sqrt(x), square = x^2, abs = abs(x),
    zscore = (x - mean(x, na.rm = TRUE)) / stats::sd(x, na.rm = TRUE),
    center = x - mean(x, na.rm = TRUE),
    rank = rank(x, na.last = "keep"),
    round = round(x, digits)))
  out[!is.finite(out)] <- NA_real_
  out
}

prep_compute_values <- function(a, op, b) {
  out <- switch(op, "+" = a + b, "-" = a - b, "*" = a * b, "/" = a / b)
  out[!is.finite(out)] <- NA_real_
  out
}

prep_bin_values <- function(x, method, n = 3L, breaks = numeric()) {
  br <- switch(method,
    width = n,
    quantile = unique(stats::quantile(x, probs = seq(0, 1, length.out = n + 1), na.rm = TRUE,
                                      names = FALSE)),
    breaks = c(-Inf, sort(unique(breaks)), Inf))
  cut(x, breaks = br, include.lowest = TRUE, dig.lab = 4L)
}

prep_merge_values <- function(x, from, to) {
  v <- as.character(x)
  lv <- levels(x)
  v[v %in% from] <- to
  factor(v, levels = unique(ifelse(lv %in% from, to, lv)))
}

# ---- checking and applying -------------------------------------------------

is_num_col <- function(df, col) col %in% names(df) && is.numeric(df[[col]]) && !is.factor(df[[col]])

#' Problems that stop a step from running on `df` (`character(0)` = fine).
#' @noRd
step_problems <- function(step, df) {
  p <- step@params
  col_problem <- function(col, numeric = TRUE) {
    if (length(col) != 1L || !col %in% names(df)) {
      return(sprintf("Variable not in the data: %s.", paste(col, collapse = ", ")))
    }
    if (numeric && !is_num_col(df, col)) return(sprintf("\"%s\" must be numeric.", col))
    if (!numeric && !is.factor(df[[col]])) return(sprintf("\"%s\" must be categorical.", col))
    character()
  }
  if (step@type == "filter") return(filter_problems(filter_from_list(p), df))
  if (step@type == "columns") {
    if (!length(p$mode) || !p$mode %in% c("keep", "drop")) return("Choose whether to keep or drop the columns.")
    if (!length(p$columns)) return("Choose at least one column.")
    miss <- setdiff(p$columns, names(df))
    if (length(miss)) return(sprintf("Variable not in the data: %s.", paste(miss, collapse = ", ")))
    if (!any(names(df) %in% p$columns == (p$mode == "keep"))) return("It would leave no columns.")
    return(character())
  }

  out <- step@output
  if (length(out) != 1L || is.na(out) || !nzchar(trimws(out))) return("Give the new column a name.")
  replaces_ok <- step@type %in% c("transform", "merge") && identical(out, p$column)
  if (out %in% names(df) && !replaces_ok) {
    return(sprintf("A column named \"%s\" already exists. Choose another name.", out))
  }

  switch(step@type,
    compute = {
      pr <- col_problem(p$left)
      if (!length(pr) && !p$op %in% .compute_ops) pr <- "Choose +, -, \u00d7 or \u00f7."
      if (!length(pr)) {
        pr <- if (isTRUE(p$right_is_column)) col_problem(p$right) else if (
          length(p$right) != 1L || !is.numeric(p$right) || !is.finite(p$right)) "Enter a number to calculate with." else character()
      }
      pr
    },
    transform = {
      pr <- col_problem(p$column)
      if (!length(pr) && !p$fn %in% names(.transform_fns)) pr <- "Choose a transformation."
      if (!length(pr) && p$fn == "round" && (length(p$digits) != 1L || is.na(p$digits))) {
        pr <- "Give the number of decimals to round to."
      }
      pr
    },
    bin = {
      pr <- col_problem(p$column)
      if (!length(pr) && !p$method %in% names(.bin_methods)) pr <- "Choose how to group."
      if (!length(pr) && p$method != "breaks" && (length(p$n) != 1L || is.na(p$n) || p$n < 2)) {
        pr <- "Use at least 2 groups."
      }
      if (!length(pr) && p$method == "breaks" && (!length(p$breaks) || anyNA(p$breaks))) {
        pr <- "Enter the cut points as numbers, e.g. 18, 30, 65."
      }
      pr
    },
    merge = {
      pr <- col_problem(p$column, numeric = FALSE)
      if (!length(pr) && (!length(p$from) || !all(p$from %in% levels(df[[p$column]])))) {
        pr <- "Choose the categories to merge."
      }
      if (!length(pr) && (length(p$to) != 1L || is.na(p$to) || !nzchar(trimws(p$to)))) {
        pr <- "Give the merged category a name."
      }
      pr
    })
}

#' Run one step on `df`; the caller has checked `step_problems()`.
#' @noRd
apply_step <- function(df, step) {
  p <- step@params
  out <- step@output
  switch(step@type,
    filter = apply_filter(df, filter_from_list(p)),
    columns = df[names(df) %in% p$columns == (p$mode == "keep")],
    compute = {
      b <- if (isTRUE(p$right_is_column)) df[[p$right]] else p$right
      df[[out]] <- prep_compute_values(df[[p$left]], p$op, b)
      df
    },
    transform = {
      df[[out]] <- prep_transform_values(df[[p$column]], p$fn, p$digits)
      df
    },
    bin = {
      df[[out]] <- prep_bin_values(df[[p$column]], p$method, p$n, p$breaks)
      df
    },
    merge = {
      df[[out]] <- prep_merge_values(df[[p$column]], p$from, p$to)
      df
    })
}

#' Run all steps in order; a step that cannot run is skipped and reported.
#'
#' @param visit Optional `function(i, step, df, problems)` called before each
#'   step with the data it sees; `problems` is empty when the step will run.
#' @return List: `data` and `problems` (one message per skipped step).
#' @noRd
apply_steps <- function(df, steps, visit = NULL) {
  problems <- character()
  for (i in seq_along(steps)) {
    step <- steps[[i]]
    pr <- step_problems(step, df)
    res <- NULL
    if (!length(pr)) {
      res <- tryCatch(apply_step(df, step), error = function(e) e)
      if (inherits(res, "error")) {
        pr <- conditionMessage(res)
        res <- NULL
      } else if (step@type == "filter" && nrow(res) == 0L) {
        pr <- "It would leave no rows."
        res <- NULL
      }
    }
    if (!is.null(visit)) visit(i, step, df, pr)
    if (length(pr)) {
      problems <- c(problems, sprintf("Step %d (%s) was skipped: %s", i, describe_step(step), pr[[1L]]))
    } else {
      df <- res
    }
  }
  list(data = df, problems = problems)
}

#' Plain-language description, used in the UI, the report and the script.
#' @noRd
describe_step <- function(step) {
  p <- step@params
  out <- step@output
  switch(step@type,
    filter = paste("Keep rows where", sub("^No filter$", "(no condition)", describe_filter(filter_from_list(p)))),
    columns = sprintf("%s %s", if (p$mode == "keep") "Keep only the columns" else "Drop the columns",
                      paste(p$columns, collapse = ", ")),
    compute = sprintf("%s = %s %s %s", out, p$left, c("+" = "+", "-" = "\u2212", "*" = "\u00d7", "/" = "\u00f7")[[p$op]],
                      if (isTRUE(p$right_is_column)) p$right else format(p$right)),
    transform = sprintf("%s = %s of %s", out, tolower(.transform_fns[[p$fn]]), p$column),
    bin = sprintf("%s = %s in %s", out, p$column, switch(p$method,
      width = sprintf("%d equal-width groups", as.integer(p$n)),
      quantile = sprintf("%d equal-count groups", as.integer(p$n)),
      breaks = paste("groups cut at", paste(format(sort(unique(p$breaks))), collapse = ", ")))),
    merge = sprintf("%s = %s with %s merged into \"%s\"", out, p$column,
                    paste0("\"", p$from, "\"", collapse = ", "), p$to),
    step@type)
}

#' A free column name for a new step, e.g. `log_income`.
#' @noRd
prep_default_name <- function(step, df) {
  p <- step@params
  base <- switch(step@type,
    compute = paste(p$left, c("+" = "plus", "-" = "minus", "*" = "times", "/" = "per")[[p$op]],
                    if (isTRUE(p$right_is_column)) p$right else format(p$right)),
    transform = paste(p$fn, p$column, sep = "_"),
    bin = paste0(p$column, "_group"),
    merge = paste0(p$column, "_merged"),
    "new_column")
  base <- gsub("[[:space:]]+", "_", base)
  name <- base
  k <- 1L
  while (name %in% names(df)) {
    k <- k + 1L
    name <- paste0(base, "_", k)
  }
  name
}

#' Check a step before adding it to `project` (against the data as the UI shows it).
#' @return Character vector of problems.
#' @noRd
prep_check_add <- function(project, step) {
  df <- project_data(project)
  pr <- step_problems(step, df)
  if (length(pr)) return(pr)
  res <- tryCatch(apply_step(df, step), error = function(e) e)
  if (inherits(res, "error")) return(conditionMessage(res))
  if (nrow(res) == 0L) return("That would leave no rows.")
  character()
}

# ---- plain-list form for saving and hashing --------------------------------

steps_to_list <- function(steps) {
  lapply(steps, function(s) list(type = s@type, output = s@output, params = s@params))
}

steps_from_list <- function(x) {
  lapply(x, function(s) PrepStep(s$type, s$output, s$params))
}

# ---- edits (each returns the modified project) -----------------------------

project_add_step <- function(project, step) {
  project@steps <- c(project@steps, list(step))
  project
}

project_remove_step <- function(project, index) {
  if (index < 1L || index > length(project@steps)) stop("No such step.", call. = FALSE)
  project@steps <- project@steps[-index]
  project
}

# ---- script export ---------------------------------------------------------

# Code of one calculation `r` from `x`, mirroring prep_transform_values().
script_transform_expr <- function(fn, digits) {
  switch(fn,
    log = "log(x)", log10 = "log10(x)", sqrt = "sqrt(x)", square = "x^2", abs = "abs(x)",
    zscore = "(x - mean(x, na.rm = TRUE)) / sd(x, na.rm = TRUE)",
    center = "x - mean(x, na.rm = TRUE)",
    rank = "rank(x, na.last = \"keep\")",
    round = sprintf("round(x, %s)", script_num(digits)))
}

#' Lines of one step; `df` is the data the step sees.
#' @noRd
script_step_lines <- function(step, df) {
  p <- step@params
  out <- script_col("data", step@output)
  head <- script_comment(describe_step(step))
  body <- switch(step@type,
    columns = return(c(head, sprintf("data <- data[%snames(data) %%in%% %s]",
                                     if (p$mode == "keep") "" else "!", script_chr(p$columns)))),
    filter = return(c(head, grep("^# Subset:", script_filter_lines(filter_from_list(p), df, "data"),
                                 invert = TRUE, value = TRUE))),
    compute = {
      b <- if (isTRUE(p$right_is_column)) script_col("data", p$right) else script_num(p$right)
      c("local({",
        sprintf("  r <- %s %s %s", script_col("data", p$left), p$op, b),
        "  r[!is.finite(r)] <- NA_real_",
        "  r",
        "})")
    },
    transform = c("local({",
                  sprintf("  x <- %s", script_col("data", p$column)),
                  sprintf("  r <- suppressWarnings(%s)", script_transform_expr(p$fn, p$digits)),
                  "  r[!is.finite(r)] <- NA_real_",
                  "  r",
                  "})"),
    bin = {
      x <- script_col("data", p$column)
      br <- switch(p$method,
        width = script_num(p$n),
        quantile = sprintf("unique(quantile(%s, probs = seq(0, 1, length.out = %s + 1), na.rm = TRUE, names = FALSE))",
                           x, script_num(p$n)),
        breaks = sprintf("c(-Inf, %s, Inf)", paste(script_num(sort(unique(p$breaks))), collapse = ", ")))
      sprintf("cut(%s, breaks = %s, include.lowest = TRUE, dig.lab = 4)", x, br)
    },
    merge = {
      col <- script_col("data", p$column)
      c("local({",
        sprintf("  v <- as.character(%s)", col),
        sprintf("  lv <- levels(%s)", col),
        sprintf("  v[v %%in%% %s] <- %s", script_chr(p$from), script_str(p$to)),
        sprintf("  factor(v, levels = unique(ifelse(lv %%in%% %s, %s, lv)))", script_chr(p$from), script_str(p$to)),
        "})")
    })
  c(head, paste0(out, " <- ", body[[1L]]), body[-1L])
}

#' Lines of the whole "Data preparation" section (empty when there are no steps).
#' @noRd
script_prep_lines <- function(project) {
  if (!length(project@steps)) return(character())
  out <- c("## ---- Data preparation ----------------------------------------------------",
           "# Steps added in STATS Studio. They run before every analysis below.")
  applied <- FALSE
  visit <- function(i, step, df, problems) {
    out <<- c(out, "")
    if (length(problems)) {
      out <<- c(out, script_comment(sprintf("Step %d skipped (%s): %s", i, describe_step(step), problems[[1L]])))
    } else {
      applied <<- TRUE
      out <<- c(out, sprintf("# Step %d", i), script_step_lines(step, df))
    }
  }
  prep <- apply_steps(apply_types(project@data, project@overrides), project@steps, visit)
  if (applied) {
    out <- c(out, "", "# Drop unused category levels",
             "data[] <- lapply(data, function(x) if (is.factor(x)) droplevels(x) else x)")
  }
  # a type set by hand on a column the steps created
  new_cols <- intersect(setdiff(names(prep$data), names(project@data)), names(project@overrides))
  if (length(new_cols)) {
    out <- c(out, "", script_type_lines(prep$data[new_cols], project_data(project)[new_cols]))
  }
  out
}
