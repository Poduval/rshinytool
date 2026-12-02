# ==== Project data page, Explore tab: UI ====
# Quick charts of one or two variables. Nothing is saved: the Visualisation
# analysis is the place for a chart to keep.

mod_data_explore_ui <- function(id) {
  ns <- NS(id)
  studio_card(title = "Explore", subtitle = "Pick one or two variables and the chart is drawn at once. Nothing is saved.",
    div(class = "filter-fields",
      uiOutput(ns("x_ui")),
      uiOutput(ns("y_ui"))),
    uiOutput(ns("message")),
    div(class = "explore-plot", plotOutput(ns("plot"), height = "420px")),
    div(tags$button(type = "button", class = "btn btn-secondary", `data-set-input` = "studio_nav",
                    `data-value` = "wiz-visualisation", studio_icon("chart", 16),
                    "Keep a chart: open Visualisation")))
}
