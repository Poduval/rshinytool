# ==== App shell: server and router ====

studio_server <- function(input, output, session) {
  state <- studio_state()

  mod_landing_server("landing", state)
  mod_data_overview_server("overview", state)
  mod_hub_server("hub", state)
  # lapply (not a for loop) so each module captures its own analysis
  lapply(analysis_registry(), function(a) mod_wizard_server(paste0("wiz_", a@id), a, state))

  output$dataset_chip <- renderUI({
    if (!state$has_data()) return(NULL)
    d <- state$data()
    span(class = "dataset-chip", studio_icon("database", 14), span(class = "dataset-name", state$rv$name),
         span(class = "dataset-dim", sprintf("%d \u00d7 %d", nrow(d), ncol(d))))
  })

  # router: the client asks, the server decides (guards against missing data)
  observeEvent(input$studio_nav, {
    view <- input$studio_nav
    if (!view %in% studio_views()) return()
    if (view %in% c("overview", "hub") || startsWith(view, "wiz-")) {
      if (!state$has_data()) {
        studio_toast(session, "Load a dataset first: upload a file or try a sample.", "warn")
        view <- "landing"
      }
    }
    state$go(view)
  })
  observeEvent(state$rv$view, session$sendCustomMessage("studio:view", list(view = state$rv$view)))
  observeEvent(list(state$rv$raw, state$rv$overrides), {
    session$sendCustomMessage("studio:reset", list())
  }, ignoreInit = TRUE)
}
