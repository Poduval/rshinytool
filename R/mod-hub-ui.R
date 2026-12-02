# ==== Analysis hub: UI ====

mod_hub_ui <- function(id) {
  ns <- NS(id)
  div(class = "page hub",
    div(class = "page-head",
      div(h1("Add an analysis"),
          p(class = "muted", textOutput(ns("subtitle"), inline = TRUE))),
      tags$button(type = "button", class = "btn btn-secondary", `data-set-input` = "studio_nav",
                  `data-value` = "project", studio_icon("left", 16), "Back to analyses")),
    div(class = "hub-grid",
      lapply(analysis_registry(), function(a) {
        tags$button(type = "button", class = "analysis-card", `data-set-input` = "studio_nav",
                    `data-value` = paste0("wiz-", a@id),
                    div(class = "analysis-icon", studio_icon(a@icon, 26)),
                    h3(a@title), p(a@description),
                    span(class = "analysis-go", "Start", studio_icon("right", 16)))
      })))
}
