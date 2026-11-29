# ==== Data profiling and type handling ====

#' Detect whether a column is analysed as numeric or categorical.
#' @noRd
detect_type <- function(x) {
  if (is.numeric(x) && !is.factor(x)) "numeric" else "categorical"
}

#' Apply user type overrides and normalise categorical columns to factors.
#'
#' @param df Data frame.
#' @param overrides Named character vector: column -> `"numeric"` or
#'   `"categorical"`.
#' @noRd
apply_types <- function(df, overrides = character()) {
  for (nm in names(df)) {
    x <- df[[nm]]
    want <- if (nm %in% names(overrides)) overrides[[nm]] else detect_type(x)
    if (want == "numeric" && !is.numeric(x)) {
      num <- suppressWarnings(as.numeric(as.character(x)))
      # only convert when no new missing values appear
      if (sum(is.na(num)) == sum(is.na(x))) {
        df[[nm]] <- num
      } else if (!is.factor(x)) {
        df[[nm]] <- factor(x)
      }
    } else if (want == "categorical" && !is.factor(x)) {
      df[[nm]] <- factor(x)
    } else if (want == "categorical" && is.factor(x)) {
      df[[nm]] <- droplevels(x)
    }
  }
  df
}

#' Column profile table.
#' @return Data frame: name, type, missing, unique, summary.
#' @noRd
profile_data <- function(df) {
  rows <- lapply(names(df), function(nm) {
    x <- df[[nm]]
    type <- detect_type(x)
    summ <- if (type == "numeric") {
      if (all(is.na(x))) "all missing" else {
        sprintf("%s to %s, mean %s", fmt_num(min(x, na.rm = TRUE)),
                fmt_num(max(x, na.rm = TRUE)), fmt_num(mean(x, na.rm = TRUE)))
      }
    } else {
      tab <- sort(table(x), decreasing = TRUE)
      top <- utils::head(tab, 3L)
      paste0(paste0(names(top), " (", top, ")", collapse = ", "),
             if (length(tab) > 3L) ", ..." else "")
    }
    data.frame(name = nm, type = type, missing = sum(is.na(x)),
               unique = length(unique(x[!is.na(x)])), summary = summ,
               stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

#' Headline numbers for the overview tiles.
#' @noRd
dataset_info <- function(df) {
  types <- vapply(df, detect_type, character(1))
  list(rows = nrow(df), cols = ncol(df),
       numeric = sum(types == "numeric"),
       categorical = sum(types == "categorical"),
       missing = sum(is.na(df)),
       complete_rows = sum(stats::complete.cases(df)))
}

#' Names of columns by type.
#' @noRd
cols_of_type <- function(df, type) {
  names(df)[vapply(df, detect_type, character(1)) == type]
}
