# ==== Data library page: UI ====
# Lists every built-in example data set with the facts measured from the data.
# Search and field filter are server-side; "Start project" creates a project.

mod_datasets_ui <- function(id) {
  ns <- NS(id)
  lib <- dataset_library()
  fields <- sort(unique(lib$field))
  div(class = "page datasets-page",
    div(class = "page-head",
      div(h1("Data library"),
          p(class = "muted", sprintf(
            "%d small and medium-sized example data sets, ready for practising tests, ANOVA, regression and clustering. Pick one to start a project.",
            nrow(lib)))),
      div(class = "page-head-actions",
        tags$button(type = "button", class = "btn btn-secondary", `data-set-input` = "studio_nav",
                    `data-value` = "new", "Back to new project"))),
    div(class = "library-filters",
      textInput(ns("query"), "Search", width = "100%",
                placeholder = "Name, topic or method, e.g. ANOVA, cars, survival"),
      selectInput(ns("field"), "Field", selectize = FALSE,
                  choices = c("All fields" = "all", stats::setNames(fields, fields)))),
    uiOutput(ns("count"), class = "library-count"),
    uiOutput(ns("cards"))
  )
}
