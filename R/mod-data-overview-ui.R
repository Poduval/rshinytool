# ==== Data overview: UI ====

mod_data_overview_ui <- function(id) {
  ns <- NS(id)
  div(class = "page overview",
    div(class = "page-head",
      div(h1(textOutput(ns("title"), inline = TRUE)),
          p(class = "muted", "Check that your data was read correctly. Change a column's type if needed.")),
      tags$button(type = "button", class = "btn btn-primary", `data-set-input` = "studio_nav",
                  `data-value` = "project", "Go to project", studio_icon("right", 18))),
    uiOutput(ns("kpis"), class = "kpi-row"),
    mod_data_prep_ui(ns("prep")),
    studio_card(title = "Columns", subtitle = "Detected type, missing values and a quick look at each variable.",
                uiOutput(ns("profile"))),
    studio_card(title = "Preview", subtitle = "First rows of the data.", uiOutput(ns("preview")))
  )
}
