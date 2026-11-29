# ==== Project: multiple testing across a chapter ====
# Every analysis that tests hypotheses lists its raw p-values in
# `AnalysisResult@pvalues`. The p-values of all items of one chapter form a
# "family": the more of them, the more likely at least one is a false positive.
# Pure R, no Shiny. Used by the project page and the report.

family_alpha <- 0.05

#' Rows (one per p-value) of one resolved item, for the chapter family.
#' @param pos Position of the item in the chapter.
#' @return Data frame: Item, Test, `p raw`; zero rows when it has no p-values.
#' @noRd
family_rows <- function(title, pos, result) {
  p <- result@pvalues
  p <- p[!is.na(p)]
  if (!length(p)) return(NULL)
  data.frame(Item = sprintf("%d. %s", pos, title), Test = names(p), `p raw` = unname(p),
             check.names = FALSE, row.names = NULL, stringsAsFactors = FALSE)
}

#' Display title of an item (custom title, else the analysis title).
#' @noRd
item_display_title <- function(item) {
  if (nzchar(item@title)) return(item@title)
  a <- if (item@type == "analysis") get_analysis(item@analysis_id)
  if (is.null(a)) item@analysis_id else a@title
}

#' All p-values of a chapter's analyses.
#' @param resolved List of `list(item =, res =)` as produced by `resolve_item()`.
#' @return Data frame (see `family_rows()`), possibly with zero rows.
#' @noRd
chapter_family <- function(resolved) {
  rows <- lapply(seq_along(resolved), function(i) {
    x <- resolved[[i]]
    if (!identical(x$res$status, "ok") || x$item@type != "analysis") return(NULL)
    family_rows(item_display_title(x$item), i, x$res$result)
  })
  rows <- rows[!vapply(rows, is.null, logical(1))]
  if (!length(rows)) {
    return(data.frame(Item = character(), Test = character(), `p raw` = numeric(),
                      check.names = FALSE, stringsAsFactors = FALSE))
  }
  do.call(rbind, rows)
}

#' Add adjusted p-values and significance flags to a family table.
#' @param method A `stats::p.adjust` method.
#' @noRd
family_adjust <- function(fam, method = "holm", alpha = family_alpha) {
  method <- adjust_method(method)
  fam[["p adj"]] <- stats::p.adjust(fam[["p raw"]], method = method)
  fam[["Significant (raw)"]] <- ifelse(fam[["p raw"]] < alpha, "Yes", "No")
  fam[["Significant (adjusted)"]] <- ifelse(fam[["p adj"]] < alpha, "Yes", "No")
  fam
}

#' Display version of a family table (formatted p-values).
#' @noRd
family_display <- function(fam) {
  fam[["p raw"]] <- fmt_p(fam[["p raw"]])
  fam[["p adj"]] <- fmt_p(fam[["p adj"]])
  fam
}

#' Plain-language warning about the number of tests in a chapter.
#' @return A string, or `NULL` when the chapter has fewer than 2 p-values.
#' @noRd
family_warning <- function(fam, alpha = family_alpha) {
  k <- nrow(fam)
  if (k < 2L) return(NULL)
  items <- length(unique(fam$Item))
  sprintf(paste0(
    "This chapter has %d p-values from %d %s. If none of the effects were real, you would still expect about %s ",
    "to come out below %s by chance (%s chance of at least one false positive). ",
    "The adjusted p-values below account for the number of tests."),
    k, items, if (items == 1L) "analysis" else "analyses",
    fmt_num(k * alpha, 2), alpha, sprintf("%.0f%%", 100 * (1 - (1 - alpha)^k)))
}

#' One-sentence summary of a family after adjustment.
#' @noRd
family_summary <- function(fam, method, alpha = family_alpha) {
  sprintf("%d of %d tests are below %s unadjusted; %d remain below it after %s adjustment, which controls %s.",
          sum(fam[["p raw"]] < alpha), nrow(fam), alpha, sum(fam[["p adj"]] < alpha),
          adjust_label(method), adjust_controls(method))
}
