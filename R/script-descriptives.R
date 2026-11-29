# ==== Descriptives: R script ====

.descriptive_code <- c(
  n = "sum(!is.na(x))", missing = "sum(is.na(x))", mean = "mean(x, na.rm = TRUE)",
  sd = "sd(x, na.rm = TRUE)", se = "sd(x, na.rm = TRUE) / sqrt(sum(!is.na(x)))",
  min = "min(x, na.rm = TRUE)", q1 = "quantile(x, 0.25, na.rm = TRUE, names = FALSE)",
  median = "median(x, na.rm = TRUE)", q3 = "quantile(x, 0.75, na.rm = TRUE, names = FALSE)",
  max = "max(x, na.rm = TRUE)")

script_descriptives <- function(df, name, id, roles, opts) {
  vars <- role_vars(roles, "vars")
  group <- role_vars(roles, "group")
  stats <- intersect(names(descriptive_stats), opts$stats %||% character())
  digits <- opt_num(opts, "digits", 2)
  types <- vapply(df[vars], detect_type, character(1))
  num_vars <- vars[types == "numeric"]
  cat_vars <- setdiff(vars[types == "categorical"], group)
  grouped <- length(group) > 0L
  g <- if (grouped) script_col(name, group)

  out <- character()
  parts <- character()
  if (length(num_vars)) {
    fields <- sprintf("  %s = %s", vapply(descriptive_stats[stats], script_str, character(1)),
                      .descriptive_code[stats])
    out <- c(out,
      sprintf("%s_describe <- function(x) c(", id),
      paste(fields, collapse = ",\n"), "  )",
      sprintf("%s_vars <- %s", id, script_chr(num_vars)))
    out <- c(out, if (!grouped) {
      c(sprintf("%s_numeric <- data.frame(Variable = %s_vars,", id, id),
        sprintf("  do.call(rbind, lapply(%s_vars, function(v) %s_describe(%s[[v]]))),", id, id, name),
        "  check.names = FALSE)",
        sprintf("%s_numeric[-1] <- round(%s_numeric[-1], %s)", id, id, script_num(digits)))
    } else {
      c(sprintf("%s_numeric <- do.call(rbind, lapply(%s_vars, function(v) {", id, id),
        sprintf("  g <- %s", g),
        "  data.frame(Variable = v, Group = levels(g),",
        sprintf("    do.call(rbind, lapply(levels(g), function(l) %s_describe(%s[[v]][g == l & !is.na(g)]))),", id, name),
        "    check.names = FALSE)",
        "}))",
        sprintf("%s_numeric[-(1:2)] <- round(%s_numeric[-(1:2)], %s)", id, id, script_num(digits)))
    })
    parts <- c(parts, sprintf("numeric = %s_numeric", id))
  }
  if (length(cat_vars)) {
    out <- c(out, sprintf("%s_freq <- list()", id))
    for (v in cat_vars) {
      out <- c(out, if (!grouped) {
        c(sprintf("%s_freq[[%s]] <- local({", id, script_str(v)),
          sprintf("  tab <- table(%s)", script_col(name, v)),
          "  cbind(Count = tab, Percent = round(100 * prop.table(tab), 1))",
          "})")
      } else {
        sprintf("%s_freq[[%s]] <- table(%s, %s)", id, script_str(v), script_col(name, v), g)
      })
    }
    parts <- c(parts, sprintf("frequencies = %s_freq", id))
  }
  out <- c(out, sprintf("%s <- list(%s)", id, paste(parts, collapse = ", ")), sprintf("print(%s)", id))

  if (length(num_vars)) {
    out <- c(out, "", "# Plots (simplified versions of the figures in the app)",
      sprintf("for (v in %s_vars) {", id),
      sprintf("  hist(%s[[v]], main = v, xlab = v)", name),
      if (grouped) sprintf("  boxplot(%s[[v]] ~ %s, main = v, xlab = %s, ylab = v)", name, g, script_str(group))
      else sprintf("  boxplot(%s[[v]], main = v, ylab = v)", name),
      sprintf("  qqnorm(%s[[v]], main = v); qqline(%s[[v]])", name, name),
      "}")
  }
  if (length(cat_vars)) {
    out <- c(out, sprintf("for (v in %s) barplot(table(%s[[v]]), main = v)", script_chr(cat_vars), name))
  }
  out
}
