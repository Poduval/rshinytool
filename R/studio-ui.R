# ==== App shell: UI ====

.studio_css <- c("tokens", "base", "layout", "components", "wizard", "results", "project", "report", "dark")
.studio_js <- c("studio", "dnd", "upload", "wizard", "project")

studio_ui <- function() {
  analyses <- analysis_registry()
  tagList(
    tags$head(
      tags$meta(charset = "utf-8"),
      tags$meta(name = "viewport", content = "width=device-width, initial-scale=1"),
      tags$title("STATS Studio"),
      lapply(.studio_css, function(f) tags$link(rel = "stylesheet", href = sprintf("studio/css/%s.css", f))),
      tags$script(src = "studio/js/theme-init.js")
    ),
    div(class = "studio-root",
      tags$a(class = "skip-link", href = "#main", "Skip to content"),
      tags$header(class = "topbar",
        tags$button(type = "button", class = "brand", `data-set-input` = "studio_nav", `data-value` = "landing",
                    span(class = "brand-mark", studio_icon("logo", 28)), span(class = "brand-name", "STATS Studio")),
        tags$nav(class = "crumbs", `aria-label` = "Sections",
          tags$button(type = "button", class = "crumb", `data-view-btn` = "landing", `data-set-input` = "studio_nav", `data-value` = "landing", "Projects"),
          tags$button(type = "button", class = "crumb", `data-view-btn` = "overview", `data-set-input` = "studio_nav", `data-value` = "overview", "Data"),
          tags$button(type = "button", class = "crumb", `data-view-btn` = "project", `data-set-input` = "studio_nav", `data-value` = "project", "Project"),
          tags$button(type = "button", class = "crumb", `data-view-btn` = "report", `data-set-input` = "studio_nav", `data-value` = "report", "Report")),
        div(class = "topbar-right",
          uiOutput("dataset_chip", inline = TRUE),
          tags$button(type = "button", class = "icon-btn theme-toggle", `aria-label` = "Toggle dark mode",
                      title = "Toggle light/dark", studio_icon("moon", 18)))),
      tags$main(id = "main",
        div(class = "view is-active", `data-view` = "landing", mod_landing_ui("landing")),
        div(class = "view", `data-view` = "new", mod_newproject_ui("new")),
        div(class = "view", `data-view` = "datasets", mod_datasets_ui("datasets")),
        div(class = "view", `data-view` = "overview", mod_data_overview_ui("overview")),
        div(class = "view", `data-view` = "project", mod_project_ui("project")),
        div(class = "view", `data-view` = "report", mod_report_ui("report")),
        div(class = "view", `data-view` = "hub", mod_hub_ui("hub")),
        lapply(analyses, function(a) {
          div(class = "view view-wizard", `data-view` = paste0("wiz-", a@id), mod_wizard_ui(paste0("wiz_", a@id), a))
        })),
      div(class = "toasts", `aria-live` = "polite"),
      lapply(.studio_js, function(f) tags$script(src = sprintf("studio/js/%s.js", f)))
    )
  )
}
