# ==== Landing page: UI ====
# Home: how the app works, what it can do, and the list of projects. Every
# project starts here ("New project" -> name + data), and every export (report,
# R code, data, project folder) is made from a project card on this page.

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
    uiOutput(ns("projects"), class = "projects-dash"),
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

# The Export menu of one project card; `ns` makes the output ids.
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
