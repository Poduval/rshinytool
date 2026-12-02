# ==== Data set detail page: UI ====
# One data set from the library or from a saved project (mod-dataset-server.R
# fills it in).

mod_dataset_ui <- function(id) {
  ns <- NS(id)
  div(class = "page dataset-page",
    tags$button(type = "button", class = "btn btn-secondary btn-sm dataset-back", `data-set-input` = "studio_nav",
                `data-value` = "datasets", studio_icon("left", 16), "Back to data library"),
    uiOutput(ns("body"), class = "dataset-body"))
}
