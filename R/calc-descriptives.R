# ==== Descriptives engine (no Shiny) ====

descriptive_stats <- c(n = "N", missing = "Missing", mean = "Mean",
                       sd = "Std. dev.", se = "Std. error", min = "Min",
                       q1 = "Q1", median = "Median", q3 = "Q3", max = "Max")

#' All descriptive statistics of one numeric vector.
#' @noRd
num_stats <- function(x) {
  miss <- sum(is.na(x))
  xs <- x[!is.na(x)]
  n <- length(xs)
  q <- if (n) stats::quantile(xs, c(0.25, 0.5, 0.75), names = FALSE) else rep(NA_real_, 3)
  s <- if (n > 1L) stats::sd(xs) else NA_real_
  c(n = n, missing = miss, mean = if (n) mean(xs) else NA_real_, sd = s,
    se = s / sqrt(n), min = if (n) min(xs) else NA_real_, q1 = q[1],
    median = q[2], q3 = q[3], max = if (n) max(xs) else NA_real_)
}

#' Descriptive statistics for numeric and categorical variables.
#'
#' @param data Data frame (types already applied).
#' @param vars Variables to describe.
#' @param group Optional grouping variable (categorical).
#' @param stats Keys of `descriptive_stats` to keep.
#' @param digits Decimal places.
#' @return List with `numeric` (data frame), `freq` (named list of data
#'   frames), `num_vars`, `cat_vars`.
#' @noRd
calc_descriptives <- function(data, vars, group = NULL,
                              stats = names(descriptive_stats), digits = 2L) {
  stats <- intersect(names(descriptive_stats), stats)
  if (!length(stats)) stop("Select at least one statistic.", call. = FALSE)
  types <- vapply(data[vars], detect_type, character(1))
  num_vars <- vars[types == "numeric"]
  cat_vars <- setdiff(vars[types == "categorical"], group)
  g <- if (length(group)) data[[group]] else NULL

  numeric <- NULL
  if (length(num_vars)) {
    rows <- lapply(num_vars, function(v) {
      if (is.null(g)) {
        cbind(data.frame(Variable = v, stringsAsFactors = FALSE),
              as.data.frame(as.list(num_stats(data[[v]])[stats]),
                            check.names = FALSE))
      } else {
        do.call(rbind, lapply(levels(g), function(l) {
          cbind(data.frame(Variable = v, Group = l, stringsAsFactors = FALSE),
                as.data.frame(as.list(num_stats(data[[v]][g == l & !is.na(g)])[stats])))
        }))
      }
    })
    numeric <- do.call(rbind, rows)
    keys <- names(numeric) %in% names(descriptive_stats)
    names(numeric)[keys] <- unname(descriptive_stats[names(numeric)[keys]])
    numeric <- round_df(numeric, digits)
  }

  freq <- list()
  for (v in cat_vars) {
    x <- data[[v]]
    tab <- table(x)
    if (is.null(g)) {
      freq[[v]] <- data.frame(Level = names(tab), Count = as.integer(tab),
                              Percent = round(100 * as.integer(tab) / sum(tab), 1),
                              stringsAsFactors = FALSE)
    } else {
      ct <- table(x, g)
      df <- as.data.frame.matrix(ct)
      df <- cbind(Level = rownames(df), df, Total = rowSums(ct), row.names = NULL)
      freq[[v]] <- df
    }
  }
  list(numeric = numeric, freq = freq, num_vars = num_vars, cat_vars = cat_vars)
}
