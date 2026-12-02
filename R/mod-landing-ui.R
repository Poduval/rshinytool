# ==== Landing page: UI ====
# Home: the projects dashboard (totals + table), how the app works and what it
# can do. Every
# project starts here ("New project" -> name + data), and every export (report,
# R code, data, project folder) is made from a project's row on this page.

landing_steps <- function() {
  list(
    list("New project", "Click New project and give it a name."),
    list("Add your data", "Upload a CSV/TSV file or start from a sample. Check the column types."),
    list("Prepare", "Add calculated columns, group values, filter rows. Nothing touches your file."),
    list("Analyse", "Pick an analysis, drag variables into place, read the plain-language results. Keep them in chapters."),
    list("Export", "From this page: a project folder with the R code, the prepared data and the report.")
  )
}

landing_features <- function() {
  list(
    list("table", "Data overview and preparation", "Profile every column, fix types, add columns, bins and filters."),
    list("folder", "Chapters", "Group analyses, give each chapter its own row subset and add notes."),
    list("download", "Reports and R code", "A self-contained report, Quarto / R Markdown files and a base-R script."),
    list("save", "Saved automatically", "Every project is kept on this computer. Come back and continue anytime.")
  )
}

mod_landing_ui <- function(id) {
  ns <- NS(id)
  div(class = "page landing",
    div(class = "hero",
      span(class = "eyebrow", "Statistics without code"),
      h1("Analyse your data in minutes."),
      p(class = "lead", "Work in projects: add your data, pick an analysis, drag variables into place and read the results in plain language. Everything runs in R, on your machine."),
      div(class = "hero-actions",
        tags$button(type = "button", class = "btn btn-primary btn-lg", `data-set-input` = "studio_nav",
                    `data-value` = "new", studio_icon("plus", 18), "New project"),
        tags$button(type = "button", class = "btn btn-secondary btn-lg", `data-set-input` = "studio_nav",
                    `data-value` = "datasets", "Browse example data"))),
    uiOutput(ns("stats")),
    div(class = "projects",
      conditionalPanel("output.has_projects", ns = ns,
        div(class = "projects-head",
          div(h2("Your projects"),
              span(class = "muted", title = paste("Saved in", workspace_dir(create = FALSE) %||% ""),
                   "Saved automatically")),
          div(class = "projects-filters",
            textInput(ns("query"), "Search", placeholder = "Project or data name"),
            selectInput(ns("sort"), "Sort", choices = workspace_sorts, selectize = FALSE)))),
      uiOutput(ns("projects"), class = "projects-dash")),
    div(class = "dropzone dropzone-compact", tabindex = "0", role = "button",
        `aria-label` = "Open a saved project file",
        studio_icon("folder", 22),
        span("Open a project file (.ssproj) from another computer or an earlier save"),
        div(class = "dropzone-input",
            fileInput(ns("project_file"), NULL, multiple = FALSE, accept = ".ssproj"))),
    div(class = "landing-guide",
      h2("How it works"),
      tags$ol(class = "steps",
        lapply(landing_steps(), function(s) {
          tags$li(class = "step", h3(s[[1]]), p(s[[2]]))
        }))),
    div(class = "landing-caps",
      h2("What you can do"),
      div(class = "cap-grid cap-grid-wide",
        lapply(analysis_registry(), function(a) {
          div(class = "cap", div(class = "cap-icon", studio_icon(a@icon, 20)),
              div(h3(a@title), p(a@description)))
        }),
        lapply(landing_features(), function(f) {
          div(class = "cap", div(class = "cap-icon", studio_icon(f[[1]], 20)),
              div(h3(f[[2]]), p(f[[3]])))
        })))
  )
}

# The Export menu of one project; `ns` makes the output ids.
landing_export_menu <- function(ns, pid) {
  dl <- function(what, label) downloadLink(ns(paste0(what, "_", pid)), label = label)
  tags$details(class = "move-menu export-menu",
    tags$summary(class = "btn btn-secondary btn-sm", studio_icon("download", 16), "Export"),
    div(class = "menu",
      dl("report", "Report (HTML)"),
      dl("qmd", "Quarto (.qmd)"),
      dl("rmd", "R Markdown (.Rmd)"),
      dl("md", "Markdown (.md)"),
      tags$button(type = "button", `data-set-input` = ns("view_code"), `data-value` = pid, "View R code"),
      dl("data", "Data (CSV)"),
      dl("file", "Project file (.ssproj)")))
}

landing_empty <- function() {
  studio_card(class = "empty-projects",
    studio_icon("folder", 28),
    h3("No projects yet"),
    p(class = "muted", "Start with a new project: name it, add your data, and it shows up here."),
    tags$button(type = "button", class = "btn btn-primary", `data-set-input` = "studio_nav",
                `data-value` = "new", studio_icon("plus", 16), "New project"))
}

# "1 chapter", "3 chapters"
count_words <- function(n, one, many = paste0(one, "s")) {
  sprintf("%s %s", format(n, big.mark = ",", trim = TRUE), if (n == 1) one else many)
}

# Short display name of an analysis type; the id itself when it is unknown.
analysis_label <- function(id) {
  for (a in analysis_registry()) if (identical(a@id, id)) return(a@title)
  id
}

# "Name 3" for the most used analysis types, then "+2 more" for the rest, so a
# long list does not stretch the tiles and rows. `counts` is named by id.
analysis_type_labels <- function(counts, max_shown = 3L) {
  counts <- unlist(counts)
  if (!length(counts)) return(character())
  counts <- counts[order(-counts, names(counts))]
  labels <- sprintf("%s %d", vapply(names(counts), analysis_label, character(1)), as.integer(counts))
  extra <- length(labels) - max_shown
  if (extra > 0L) c(labels[seq_len(max_shown)], sprintf("+%d more", extra)) else labels
}

# The row of key indicators, from workspace_totals().
landing_stats <- function(totals) {
  num <- function(x) format(x, big.mark = ",", trim = TRUE)
  stat <- function(value, label, detail = NULL) {
    div(class = "stat",
        span(class = "stat-value", value),
        span(class = "stat-label", label),
        if (!is.null(detail)) span(class = "stat-detail", detail))
  }
  types <- if (length(totals$by_type)) {
    paste(analysis_type_labels(totals$by_type), collapse = " \u00b7 ")
  } else "None saved yet"
  div(class = "project-stats", role = "group", `aria-label` = "Totals over all projects",
    stat(num(totals$projects), if (totals$projects == 1L) "Project" else "Projects"),
    stat(format_bytes(totals$bytes), "Data", count_words(totals$rows, "row")),
    stat(num(totals$analyses), if (totals$analyses == 1L) "Saved analysis" else "Saved analyses", types),
    stat(num(totals$steps), if (totals$steps == 1L) "Preparation step" else "Preparation steps"),
    stat(num(totals$chapters), if (totals$chapters == 1L) "Chapter" else "Chapters",
         count_words(totals$notes, "note")))
}

# One row per project (rows of workspace_list()); `current` is the open one.
landing_project_table <- function(d, ns, current = NULL) {
  row <- function(i) {
    r <- d[i, ]
    is_open <- identical(r$id, current)
    types <- r$by_type[[1L]]
    # data-label names the cell when the table is stacked on narrow screens
    cell <- function(label, ...) tags$td(`data-label` = label, ...)
    tags$tr(class = if (is_open) "is-open",
      tags$th(scope = "row", class = "project-name",
        span(class = "name", r$name),
        if (is_open) span(class = "badge-open", "Open now")),
      cell("Data",
        div(r$data_name),
        div(class = "sub", sprintf("%s \u00d7 %d \u00b7 %s",
                                   format(r$rows, big.mark = ",", trim = TRUE), r$cols,
                                   format_bytes(r$bytes)))),
      cell("Analyses",
        span(class = "count", r$analyses),
        lapply(analysis_type_labels(types), function(label) span(class = "type-chip", label))),
      cell("Contents",
        div(count_words(r$steps, "prep step")),
        div(class = "sub", paste(count_words(r$chapters, "chapter"), count_words(r$notes, "note"),
                                 sep = " \u00b7 "))),
      cell("Saved", span(class = "saved", time_ago(r$saved_at))),
      tags$td(class = "project-actions",
        div(
          tags$button(type = "button", class = "btn btn-primary btn-sm",
                      `data-set-input` = ns("open_project"), `data-value` = r$id,
                      if (is_open) "Continue" else "Open"),
          downloadLink(ns(paste0("folder_", r$id)), class = "btn btn-secondary btn-sm",
                       title = "Download a folder with the R code, the prepared data (.RData) and the report",
                       label = tagList(studio_icon("save", 16), "Save")),
          landing_export_menu(ns, r$id),
          # the open project cannot be deleted; keep its place so buttons line up
          if (is_open) span(class = "icon-spacer") else {
            tags$button(type = "button", class = "icon-btn", `data-set-input` = ns("delete_project"),
                        `data-value` = r$id, `aria-label` = "Delete project", title = "Delete project",
                        `data-confirm` = sprintf("Delete \"%s\" from your projects? This cannot be undone.", r$name),
                        studio_icon("trash", 16))
          })))
  }
  tags$table(class = "project-table",
    tags$thead(tags$tr(lapply(c("Project", "Data", "Analyses", "Contents", "Saved"),
                              function(h) tags$th(scope = "col", h)),
                       tags$th(scope = "col", span(class = "sr-only", "Actions")))),
    tags$tbody(lapply(seq_len(nrow(d)), row)))
}
