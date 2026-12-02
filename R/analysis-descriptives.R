# ==== Descriptives: module spec ====

analysis_descriptives <- function() {
  Analysis(
    id = "descriptives",
    title = "Descriptive statistics",
    description = "Summarise variables with means, spread, quartiles and frequency tables, with histograms, boxplots and bar charts.",
    icon = "summary",
    roles = list(
      RoleSpec("vars", "Variables", "any", multiple = TRUE,
               hint = "Numeric variables get statistics, categorical ones frequency tables"),
      RoleSpec("group", "Group by", "categorical", required = FALSE,
               hint = "Optional: split every summary by a group")
    ),
    options_ui = function(opt) {
      tagList(
        checkboxGroupInput(opt("stats"), "Statistics",
          choices = stats::setNames(names(descriptive_stats), unname(descriptive_stats)),
          selected = c("n", "missing", "mean", "sd", "min", "median", "max")),
        numericInput(opt("digits"), "Decimal places", 2, min = 0, max = 8, step = 1)
      )
    },
    plot_options_ui = function(popt) {
      tagList(
        sliderInput(popt("bins"), "Histogram bins", min = 5, max = 50, value = 15, step = 1),
        checkboxInput(popt("density"), "Overlay density curve", FALSE)
      )
    },
    run = run_descriptives,
    script = script_descriptives,
    info = info_descriptives(),
    method_help = method_help_descriptives
  )
}

run_descriptives <- function(data, roles, opts) {
  vars <- role_vars(roles, "vars")
  group <- role_vars(roles, "group")
  stats <- opts$stats %||% character()
  res <- calc_descriptives(data, vars, if (length(group)) group else NULL,
                           stats = stats, digits = opt_num(opts, "digits", 2))
  tables <- list()
  if (!is.null(res$numeric)) tables[["Numeric summary"]] <- res$numeric
  for (v in names(res$freq)) tables[[paste("Frequencies:", v)]] <- res$freq[[v]]

  plots <- list()
  if (length(res$num_vars)) {
    plots[["Histogram"]] <- plot_desc_hist
    plots[["Boxplot"]] <- plot_desc_box
    plots[["Normal Q-Q"]] <- plot_desc_qq
  }
  if (length(res$cat_vars)) plots[["Bar chart"]] <- plot_desc_bar

  notes <- character()
  n_miss <- sum(is.na(data[vars]))
  if (n_miss) notes <- sprintf("%d missing value(s) were excluded variable by variable.", n_miss)
  AnalysisResult(
    methods = methods_descriptives(res, stats, group),
    tables = tables, plots = plots, notes = notes,
    summary = sprintf("Described %d variable(s) across %d rows%s.", length(vars),
                      nrow(data), if (length(group)) paste0(", grouped by ", group) else ""),
    payload = list(data = data, num_vars = res$num_vars, cat_vars = res$cat_vars,
                   group = group,
                   group_values = if (length(group)) data[[group]] else NULL)
  )
}

methods_descriptives <- function(res, stats, group) {
  out <- character()
  by <- if (length(group)) sprintf(" separately for each level of %s", group) else ""
  if (length(res$num_vars)) {
    phrases <- .descriptive_phrases[intersect(names(.descriptive_phrases), stats)]
    out <- c(out, sprintf("For the numeric %s %s, %s %s computed%s.",
                          methods_plural("variable", length(res$num_vars)), methods_and(res$num_vars),
                          methods_and(unname(phrases)), if (length(phrases) == 1L) "was" else "were", by))
  }
  if (length(res$cat_vars)) {
    how <- if (length(group)) {
      sprintf("counts within each level of %s", group)
    } else "counts and percentages"
    out <- c(out, sprintf("The categorical %s %s %s summarised by %s.",
                          methods_plural("variable", length(res$cat_vars)), methods_and(res$cat_vars),
                          if (length(res$cat_vars) == 1L) "was" else "were", how))
  }
  c(out, "Missing values were excluded variable by variable.")
}
