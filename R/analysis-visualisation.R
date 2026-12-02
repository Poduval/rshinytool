# ==== Visualisation: module spec ====

analysis_visualisation <- function() {
  Analysis(
    id = "visualisation",
    title = "Visualisation",
    description = "Draw your data as scatter, line, bar, pie or box plots, with no test or model involved.",
    icon = "chart",
    roles = list(
      RoleSpec("x", "X variable", "any", hint = "Numeric for scatter and line plots, categorical for bar and pie charts"),
      RoleSpec("y", "Y variable", "any", required = FALSE,
               hint = "Numeric for scatter and line plots; optional for bar, pie and box plots"),
      RoleSpec("group", "Colour by", "categorical", required = FALSE,
               hint = "Optional: one colour per group (scatter, line and bar plots)")
    ),
    options_ui = function(opt) {
      tagList(
        radioButtons(opt("type"), "Chart type",
                     choices = stats::setNames(names(viz_types), unname(viz_types))),
        selectInput(opt("stat"), "Bar height (when a Y variable is given)",
                    choices = stats::setNames(names(viz_bar_stats), unname(viz_bar_stats)),
                    selected = "mean"))
    },
    plot_options_ui = function(popt) {
      tagList(
        textInput(popt("title"), "Title (blank for automatic)", ""),
        checkboxInput(popt("trend"), "Scatter: add a linear trend line", FALSE),
        checkboxInput(popt("points"), "Line: mark the data points", TRUE),
        checkboxInput(popt("horizontal"), "Bar and box: horizontal", FALSE),
        checkboxInput(popt("pct_labels"), "Pie: show percentages", TRUE))
    },
    run = run_visualisation,
    script = script_visualisation,
    info = info_visualisation(),
    method_help = method_help_visualisation
  )
}

run_visualisation <- function(data, roles, opts) {
  type <- opt_chr(opts, "type", "scatter")
  res <- calc_visualisation(data, type, role_vars(roles, "x"), role_vars(roles, "y"),
                            role_vars(roles, "group"), opt_chr(opts, "stat", "count"))
  fn <- switch(res$type, scatter = plot_viz_scatter, line = plot_viz_line, bar = plot_viz_bar,
               pie = plot_viz_pie, box = plot_viz_box)
  AnalysisResult(
    tables = stats::setNames(list(res$summary), if (type == "pie" || type == "bar") "Plotted values" else "Plotted data summary"),
    plots = stats::setNames(list(fn), viz_types[[res$type]]),
    notes = res$notes,
    summary = sprintf("%s of %d row(s)%s.", viz_types[[res$type]], res$n,
                      if (res$type %in% c("scatter", "line")) sprintf(": %s against %s", res$ylab, res$xlab) else ""),
    payload = list(res = res),
    methods = methods_visualisation(res))
}

methods_visualisation <- function(res) {
  what <- switch(res$type,
    scatter = sprintf("A scatter plot of %s against %s was drawn", res$ylab, res$xlab),
    line = sprintf("A line plot of %s against %s, ordered by %s, was drawn", res$ylab, res$xlab, res$xlab),
    bar = sprintf("A bar plot of %s by %s was drawn", tolower(res$ylab), res$xlab),
    pie = sprintf("A pie chart of %s by %s was drawn", tolower(res$ylab), res$xlab),
    box = sprintf("A box plot of %s%s was drawn", res$ylab,
                  if (nzchar(res$xlab)) paste(" by", res$xlab) else ""))
  by <- if (!is.null(res$glab)) sprintf(", with colours by %s", res$glab) else ""
  c(sprintf("%s%s using %d complete observation(s).", what, by, res$n),
    if (res$dropped > 0L) sprintf("%d row(s) with missing values were excluded.", res$dropped))
}
