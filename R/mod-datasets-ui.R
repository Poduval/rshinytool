# ==== Data library page: UI ====
# All data the app knows: the data of saved projects and every built-in example
# set. Search and field filter are server-side; each entry has a detail page
# (mod-dataset-*.R) and built-in sets can start a project directly.

mod_datasets_ui <- function(id) {
  ns <- NS(id)
  lib <- dataset_library()
  fields <- sort(unique(lib$field))
  div(class = "page datasets-page",
    div(class = "page-head",
      div(h1("Data library"),
          p(class = "muted", sprintf(
            "Your own data and %d example data sets for practising tests, ANOVA, regression and clustering. Open one to see what is in it.",
            nrow(lib)))),
      div(class = "page-head-actions",
        tags$button(type = "button", class = "btn btn-secondary", `data-set-input` = "studio_nav",
                    `data-value` = "new", studio_icon("plus", 16), "New project"))),
    div(class = "library-filters",
      textInput(ns("query"), "Search", width = "100%",
                placeholder = "Name, topic or method, e.g. ANOVA, cars, survival"),
      selectInput(ns("field"), "Field", selectize = FALSE,
                  choices = c("All fields" = "all", stats::setNames(fields, fields)))),
    uiOutput(ns("mine"), class = "library-mine"),
    h2("Built-in example data"),
    uiOutput(ns("count"), class = "library-count"),
    uiOutput(ns("cards"))
  )
}
