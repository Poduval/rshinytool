# ==== App shell: server and router ====

studio_server <- function(input, output, session) {
  state <- studio_state()

  mod_landing_server("landing", state)
  mod_data_overview_server("overview", state)
  mod_hub_server("hub", state)
  mod_project_server("project", state)
  # lapply (not a for loop) so each module captures its own analysis
  lapply(analysis_registry(), function(a) mod_wizard_server(paste0("wiz_", a@id), a, state))

  output$dataset_chip <- renderUI({
    if (!state$has_data()) return(NULL)
    d <- state$data()
    span(class = "dataset-chip", studio_icon("database", 14), span(class = "dataset-name", state$project()@name),
         span(class = "dataset-dim", sprintf("%d \u00d7 %d", nrow(d), ncol(d))))
  })

  # router: the client asks, the server decides (guards against missing data)
  observeEvent(input$studio_nav, {
    view <- input$studio_nav
    if (!view %in% studio_views()) return()
    if (view != "landing" && !state$has_data()) {
      studio_toast(session, "Load a dataset first: upload a file or open a project.", "warn")
      view <- "landing"
    }
    if (state$has_data() && (view %in% c("project", "hub") || startsWith(view, "wiz-"))) {
      state$ensure_chapter()
    }
    # an analysis opened from outside the wizards always starts clean
    if (startsWith(view, "wiz-") && !startsWith(state$rv$view, "wiz-")) state$bump_reset()
    state$go(view)
  })
  observeEvent(state$rv$view, session$sendCustomMessage("studio:view", list(view = state$rv$view)))
  observeEvent(state$rv$reset, {
    session$sendCustomMessage("studio:reset", list())
  }, ignoreInit = TRUE)

  # Save and export: the browser downloads the project file, the report, the
  # R script or the data.
  output$project_ctl <- renderUI({
    if (!state$has_data()) return(NULL)
    tagList(
      tags$details(class = "move-menu export-menu",
        tags$summary(class = "btn btn-secondary btn-sm", studio_icon("download", 16), "Export"),
        div(class = "menu",
          downloadLink("export_report", label = "Report (HTML)"),
          downloadLink("export_script", label = "R script"),
          downloadLink("export_data", label = "Data (CSV)"))),
      downloadLink("save_project", class = "btn btn-secondary btn-sm",
                   label = tagList(studio_icon("save", 16), "Save project")))
  })
  output$export_report <- downloadHandler(
    filename = function() paste0(slugify(state$project()@name), "-report.html"),
    content = function(file) write_report(state$project(), file, cache = state$cache)
  )
  output$export_script <- downloadHandler(
    filename = function() paste0(slugify(state$project()@name), ".R"),
    content = function(file) write_script(state$project(), file, cache = state$cache)
  )
  output$export_data <- downloadHandler(
    filename = function() script_data_file(state$project()),
    content = function(file) write_data_csv(state$project(), file)
  )
  output$save_project <- downloadHandler(
    filename = function() paste0(slugify(state$project()@name), ".ssproj"),
    content = function(file) save_project(state$project(), file)
  )
}
