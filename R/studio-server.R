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
    tags$button(type = "button", class = "dataset-chip", `data-set-input` = "studio_nav",
                `data-value` = "project", title = "The project you are working on",
                span(class = "dataset-label", "Project"),
                span(class = "dataset-name", state$project()@name),
                span(class = "dataset-dim", sprintf("%d \u00d7 %d", nrow(d), ncol(d))))
  })

  # Autosave the open project into the workspace (the dashboard on the
  # landing page lists it), shortly after the last edit.
  autosave <- debounce(reactive(list(project = state$project(), id = state$rv$project_id)), 1500)
  observeEvent(autosave(), {
    x <- autosave()
    req(x$project, x$id)
    tryCatch({
      if (!is.null(workspace_save(x$project, x$id))) state$workspace_changed()
    }, error = function(e) {
      studio_toast(session, paste("Could not autosave the project:", conditionMessage(e)), "warn")
    })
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

  # Save and export: the browser downloads the project file, the report or the
  # data; the R code is viewed and copied from a dialog.
  output$project_ctl <- renderUI({
    if (!state$has_data()) return(NULL)
    tagList(
      tags$details(class = "move-menu export-menu",
        tags$summary(class = "btn btn-secondary btn-sm", studio_icon("download", 16), "Export"),
        div(class = "menu",
          downloadLink("export_report", label = "Report (HTML)"),
          downloadLink("export_qmd", label = "Quarto (.qmd)"),
          downloadLink("export_rmd", label = "R Markdown (.Rmd)"),
          downloadLink("export_md", label = "Markdown (.md)"),
          actionLink("view_code", label = "View R code"),
          downloadLink("export_data", label = "Data (CSV)"))),
      downloadLink("save_project", class = "btn btn-secondary btn-sm",
                   label = tagList(studio_icon("save", 16), "Save project")))
  })
  report_download <- downloadHandler(
    filename = function() paste0(slugify(state$project()@name), "-report.html"),
    content = function(file) write_report(state$project(), file, cache = state$cache)
  )
  output$export_report <- report_download        # Export menu in the top bar
  output$export_report_page <- report_download   # button on the project page
  # Text formats: a zip with the document and its figures/ folder.
  md_download <- function(format) {
    downloadHandler(
      filename = function() paste0(slugify(state$project()@name), "-", format, ".zip"),
      content = function(file) write_markdown_zip(state$project(), file, format, cache = state$cache)
    )
  }
  output$export_qmd <- md_download("qmd")
  output$export_rmd <- md_download("rmd")
  output$export_md <- md_download("md")
  # The R code is shown in a dialog (with a copy icon) instead of downloaded.
  observeEvent(input$view_code, {
    code <- tryCatch(build_script(state$project(), cache = state$cache),
                     error = function(e) {
                       studio_toast(session, conditionMessage(e), "error")
                       NULL
                     })
    if (!is.null(code)) {
      session$sendCustomMessage("studio:code", list(title = "R code", code = code))
    }
  })
  output$export_data <- downloadHandler(
    filename = function() script_data_file(state$project()),
    content = function(file) write_data_csv(state$project(), file)
  )
  output$save_project <- downloadHandler(
    filename = function() paste0(slugify(state$project()@name), ".ssproj"),
    content = function(file) save_project(state$project(), file)
  )
}
