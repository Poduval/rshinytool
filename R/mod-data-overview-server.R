# ==== Data overview: server ====

mod_data_overview_server <- function(id, state) {
  moduleServer(id, function(input, output, session) {
    mod_data_prep_server("prep", state)
    output$title <- renderText(if (state$has_data()) state$project()@data_name else "Your data")

    output$kpis <- renderUI({
      d <- state$data()
      i <- dataset_info(d)
      tagList(
        kpi_tile("Rows", format(i$rows, big.mark = ","), sprintf("%d complete", i$complete_rows), "table"),
        kpi_tile("Columns", i$cols, NULL, "grid"),
        kpi_tile("Numeric", i$numeric, "measures", "bars"),
        kpi_tile("Categorical", i$categorical, "groups & labels", "summary"),
        kpi_tile("Missing cells", format(i$missing, big.mark = ","),
                 sprintf("%.1f%% of all cells", 100 * i$missing / max(1, i$rows * i$cols)), "alert")
      )
    })

    output$profile <- renderUI({
      p <- profile_data(state$data())
      rows <- lapply(seq_len(nrow(p)), function(i) {
        other <- if (p$type[i] == "numeric") "categorical" else "numeric"
        tags$tr(
          tags$td(var_chip(p$name[i], p$type[i])),
          tags$td(span(class = paste("type-pill", p$type[i]), p$type[i])),
          tags$td(class = "num", p$missing[i]),
          tags$td(class = "num", p$unique[i]),
          tags$td(class = "summary-cell", p$summary[i]),
          tags$td(tags$button(type = "button", class = "btn-link", `data-set-input` = session$ns("toggle_type"),
                              `data-value` = p$name[i], paste("Treat as", other))))
      })
      div(class = "table-wrap",
          tags$table(class = "data-table profile-table",
            tags$thead(tags$tr(tags$th("Variable"), tags$th("Type"), tags$th(class = "num", "Missing"),
                               tags$th(class = "num", "Unique"), tags$th("Summary"), tags$th(""))),
            tags$tbody(rows)))
    })

    output$preview <- renderUI(results_table(utils::head(state$data(), 8L), max_rows = 8L))

    observeEvent(input$toggle_type, {
      var <- input$toggle_type
      d <- state$data()
      req(var %in% names(d))
      want <- if (detect_type(d[[var]]) == "numeric") "categorical" else "numeric"
      test <- apply_types(project_prepared(state$project())$data[var], stats::setNames(want, var))
      if (detect_type(test[[var]]) != want) {
        studio_toast(session, sprintf("\"%s\" contains text, so it cannot be treated as numeric.", var), "warn")
        return()
      }
      state$set_override(var, want)
    })
  })
}
