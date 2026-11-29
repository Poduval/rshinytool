# ==== Data preparation: UI ====
# A card on the data overview page: the ordered steps (new columns,
# transformations, bins, merged categories, row filters) and a form to add one.
# Steps run on the whole dataset, before any chapter filter.

mod_data_prep_ui <- function(id) {
  ns <- NS(id)
  kinds <- c("Calculate a new column" = "compute", "Transform a column" = "transform",
             "Group a number into bins" = "bin", "Merge categories" = "merge",
             "Filter rows" = "filter")
  # conditionalPanel(ns = ns) prefixes the input names itself
  cond <- function(kind) sprintf("input['kind'] == '%s'", kind)
  studio_card(
    class = "prep-card",
    title = "Prepare your data",
    subtitle = paste("Add columns, transform variables and filter rows. These steps run first, on every",
                     "analysis; each chapter can then narrow the rows further with its own filter."),
    uiOutput(ns("steps")),
    tags$details(class = "filter-form",
      tags$summary("Add a step"),
      div(class = "filter-fields",
        selectInput(ns("kind"), "What do you want to do?", choices = kinds, selectize = FALSE)),
      conditionalPanel(cond("compute"), ns = ns,
        div(class = "filter-fields",
          uiOutput(ns("c_left_ui")),
          selectInput(ns("c_op"), "Operation",
                      choices = c("+ add" = "+", "\u2212 subtract" = "-", "\u00d7 multiply" = "*", "\u00f7 divide" = "/"),
                      selectize = FALSE),
          radioButtons(ns("c_right_kind"), "with", choices = c("a column" = "column", "a number" = "value"),
                       inline = TRUE),
          conditionalPanel("input['c_right_kind'] == 'column'", ns = ns, uiOutput(ns("c_right_ui"))),
          conditionalPanel("input['c_right_kind'] == 'value'", ns = ns,
                           numericInput(ns("c_value"), "Number", value = 1)))),
      conditionalPanel(cond("transform"), ns = ns,
        div(class = "filter-fields",
          uiOutput(ns("t_col_ui")),
          selectInput(ns("t_fn"), "Transformation", choices = stats::setNames(names(.transform_fns), .transform_fns),
                      selectize = FALSE),
          conditionalPanel("input['t_fn'] == 'round'", ns = ns,
                           numericInput(ns("t_digits"), "Decimals", value = 0, min = 0, max = 10)))),
      conditionalPanel(cond("bin"), ns = ns,
        div(class = "filter-fields",
          uiOutput(ns("b_col_ui")),
          selectInput(ns("b_method"), "Group by", selectize = FALSE,
                      choices = c("Equal-width groups" = "width", "Equal-count groups (quantiles)" = "quantile",
                                  "My own cut points" = "breaks")),
          conditionalPanel("input['b_method'] != 'breaks'", ns = ns,
                           numericInput(ns("b_n"), "Number of groups", value = 3, min = 2, max = 20)),
          conditionalPanel("input['b_method'] == 'breaks'", ns = ns,
                           textInput(ns("b_breaks"), "Cut points", placeholder = "e.g. 18, 30, 65")))),
      conditionalPanel(cond("merge"), ns = ns,
        div(class = "filter-fields",
          uiOutput(ns("m_col_ui")), uiOutput(ns("m_from_ui")),
          textInput(ns("m_to"), "Merged category name"))),
      conditionalPanel(cond("filter"), ns = ns,
        div(class = "filter-fields",
          uiOutput(ns("f_col_ui")), uiOutput(ns("f_op_ui")), uiOutput(ns("f_val_ui")))),
      div(class = "filter-fields",
        conditionalPanel("input['kind'] != 'filter'", ns = ns,
          textInput(ns("out"), "Name of the new column", placeholder = "Leave empty to choose a name for me")),
        actionButton(ns("add"), "Add step", class = "btn btn-secondary")),
      p(class = "muted", "Steps are saved with the project and written into the exported R script.")))
}
