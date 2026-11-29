# ==== Result helpers: formatting, tidiers, utilities ====

#' Format a number compactly for display.
#' @noRd
fmt_num <- function(x, digits = 4L) {
  ifelse(is.na(x), "NA", format(signif(x, digits), trim = TRUE, scientific = FALSE,
                                drop0trailing = TRUE))
}

#' Format p-values the way statistical software does.
#' @noRd
fmt_p <- function(p) {
  vapply(p, function(v) {
    if (is.na(v)) "NA" else if (v < 0.0001) "<0.0001" else sprintf("%.4f", v)
  }, character(1))
}

#' Quote a column name for use inside a formula.
#' @noRd
bq <- function(x) paste0("`", x, "`")

#' Build `response ~ term1 + term2` safely for arbitrary column names.
#' @noRd
make_formula <- function(response, terms) {
  stats::reformulate(bq(terms), response = bq(response))
}

#' Round all numeric columns of a data frame.
#' @noRd
round_df <- function(df, digits = 4L) {
  num <- vapply(df, is.numeric, logical(1))
  df[num] <- lapply(df[num], round, digits = digits)
  df
}

#' Plain-language reading of a p-value.
#' @noRd
interpret_p <- function(p, alpha = 0.05, what = "an effect") {
  if (is.na(p)) return("The p-value could not be computed for this data.")
  ps <- fmt_p(p)
  lhs <- if (startsWith(ps, "<")) paste0("p ", ps) else paste0("p = ", ps)
  if (p < alpha) {
    sprintf("%s is below %s: there is statistically significant evidence of %s.", lhs, alpha, what)
  } else {
    sprintf("%s is not below %s: no statistically significant evidence of %s.", lhs, alpha, what)
  }
}

#' Run code with a fixed RNG seed and restore the caller's RNG state.
#' @noRd
with_seed <- function(seed, expr) {
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  if (had) old <- get(".Random.seed", envir = globalenv())
  on.exit({
    if (had) assign(".Random.seed", old, envir = globalenv())
    else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) {
      rm(".Random.seed", envir = globalenv())
    }
  }, add = TRUE)
  set.seed(seed)
  expr
}

#' Tidy an `htest` into a one-row-per-statistic table.
#' @noRd
tidy_htest <- function(x) {
  out <- list(Test = x$method)
  if (!is.null(x$statistic)) out[[names(x$statistic)[1]]] <- unname(x$statistic)[1]
  if (!is.null(x$parameter)) {
    for (i in seq_along(x$parameter)) out[[names(x$parameter)[i]]] <- unname(x$parameter)[i]
  }
  out[["p-value"]] <- x$p.value
  if (!is.null(x$estimate)) {
    nm <- names(x$estimate)
    if (length(x$estimate) == 1L) {
      out[["Estimate"]] <- unname(x$estimate)
    } else for (i in seq_along(x$estimate)) out[[nm[i]]] <- unname(x$estimate[i])
  }
  if (!is.null(x$conf.int)) {
    out[["CI lower"]] <- x$conf.int[1]
    out[["CI upper"]] <- x$conf.int[2]
  }
  as.data.frame(out, check.names = FALSE, stringsAsFactors = FALSE)
}

#' Tidy a coefficient matrix with row names into a data frame.
#' @noRd
tidy_matrix <- function(m, first = "Term") {
  df <- data.frame(rownames(m), as.data.frame(m), check.names = FALSE,
                   stringsAsFactors = FALSE, row.names = NULL)
  names(df)[1] <- first
  df
}

#' Null-coalescing operator (base R only has it from 4.4).
#' @noRd
`%||%` <- function(a, b) if (is.null(a)) b else a

#' Read a numeric option with a default for missing / NA input.
#' @noRd
opt_num <- function(opts, name, default) {
  v <- suppressWarnings(as.numeric(opts[[name]]))
  if (length(v) != 1L || is.na(v)) default else v
}

#' Read a logical option with a default.
#' @noRd
opt_flag <- function(opts, name, default = FALSE) {
  v <- opts[[name]]
  if (is.null(v) || length(v) != 1L || is.na(v)) default else isTRUE(v)
}

#' Read a string option with a default.
#' @noRd
opt_chr <- function(opts, name, default) {
  v <- opts[[name]]
  if (is.null(v) || length(v) != 1L || is.na(v) || !nzchar(v)) default else as.character(v)
}

#' Split a numeric variable by a grouping factor into a summary table.
#' @noRd
group_summary <- function(x, g, digits = 4L) {
  lv <- levels(g)
  out <- do.call(rbind, lapply(lv, function(l) {
    v <- x[g == l & !is.na(g)]
    v <- v[!is.na(v)]
    data.frame(Group = l, N = length(v), Mean = mean(v),
               `Std. dev.` = if (length(v) > 1L) stats::sd(v) else NA_real_,
               Median = stats::median(v), check.names = FALSE,
               stringsAsFactors = FALSE)
  }))
  round_df(out, digits)
}
