# ==== Data library page: server ====
# Renders the filtered list and starts a project from the chosen data set.

mod_datasets_server <- function(id, state) {
  moduleServer(id, function(input, output, session) {
    lib <- dataset_library()
    ns <- session$ns

    shown <- reactive(filter_library(lib, input$query, input$field %||% "all"))

    output$count <- renderUI({
      n <- nrow(shown())
      p(class = "muted", sprintf("%d of %d data sets", n, nrow(lib)))
    })

    output$cards <- renderUI({
      d <- shown()
      if (!nrow(d)) {
        return(div(class = "empty-note", p("No data set matches. Try another word or choose all fields.")))
      }
      div(class = "library-grid", lapply(seq_len(nrow(d)), function(i) library_card(d[i, ], ns)))
    })

    lapply(lib$id, function(ds) {
      observeEvent(input[[paste0("use_", ds)]], {
        df <- load_library_dataset(ds)
        if (is.null(df)) {
          studio_toast(session, "This data set is not available on this computer.", "error")
          return()
        }
        state$set_data(df, ds, name = lib$title[lib$id == ds])
        studio_toast(session, sprintf("Loaded \"%s\": %d rows, %d columns.", ds, nrow(df), ncol(df)),
                     "success")
      })
    })
  })
}

# One card: title, text, facts and the button.
library_card <- function(row, ns) {
  chip <- function(label, value) span(class = "lib-fact", span(class = "lib-fact-v", value), label)
  miss <- if (row$missing > 0) sprintf("%.1f%% missing", 100 * row$missing) else "no missing values"
  div(class = "library-card",
    div(class = "library-card-head",
        h3(row$title), span(class = "lib-field", row$field)),
    p(class = "lib-id", tags$code(row$id), " ", span(class = "muted", paste0("from {", row$package, "}"))),
    p(row$about),
    div(class = "lib-facts",
        chip("rows", format(row$rows, big.mark = ",")),
        chip("columns", row$cols),
        chip("numeric", row$numeric),
        chip("categorical", row$categorical)),
    p(class = "muted lib-small", miss),
    p(class = "lib-good", tags$strong("Good for: "), row$good_for),
    actionButton(ns(paste0("use_", row$id)), "Start project", class = "btn btn-primary btn-sm"))
}
