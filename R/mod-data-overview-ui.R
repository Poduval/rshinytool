# ==== Project data page: UI ====
# The data of the open project, in tabs: look (Overview), change (Prepare) and
# chart (Explore). A new data tool is one more entry here.

mod_data_overview_ui <- function(id) {
  ns <- NS(id)
  div(class = "page overview",
    div(class = "page-head",
      div(h1(textOutput(ns("title"), inline = TRUE)),
          p(class = "muted", "Check how your data was read, prepare it and look at it. These tabs belong to this project only.")),
      tags$button(type = "button", class = "btn btn-primary", `data-set-input` = "studio_nav",
                  `data-value` = "project", "Go to analyses", studio_icon("right", 18))),
    div(class = "tabset",
      div(class = "tab-bar", role = "tablist",
        data_tab_button("overview", "Overview", active = TRUE),
        data_tab_button("prepare", "Prepare"),
        data_tab_button("explore", "Explore")),
      div(class = "tab-panel is-active", `data-tab` = "overview",
        uiOutput(ns("kpis"), class = "kpi-row"),
        studio_card(title = "Columns", subtitle = "Detected type, missing values and a quick look at each variable. Change a type if needed.",
                    uiOutput(ns("profile"))),
        studio_card(title = "Preview", subtitle = "First rows of the data.", uiOutput(ns("preview")))),
      div(class = "tab-panel", `data-tab` = "prepare",
        mod_data_prep_ui(ns("prep")),
        studio_card(title = "Result", p(class = "muted", textOutput(ns("prepared_size"), inline = TRUE)),
                    uiOutput(ns("prepared")))),
      div(class = "tab-panel", `data-tab` = "explore",
        mod_data_explore_ui(ns("explore"))))
  )
}

data_tab_button <- function(tab, label, active = FALSE) {
  tags$button(type = "button", role = "tab", class = if (active) "tab-btn is-active" else "tab-btn",
              `data-tab` = tab, label)
}
