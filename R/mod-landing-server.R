# ==== Landing page: server ====

mod_landing_server <- function(id, state) {
  moduleServer(id, function(input, output, session) {
    observeEvent(input$project_file, {
      f <- input$project_file
      p <- withCallingHandlers(
        tryCatch(load_project(f$datapath), error = function(e) {
          studio_toast(session, conditionMessage(e), "error")
          NULL
        }),
        warning = function(w) {
          studio_toast(session, conditionMessage(w), "warn")
          invokeRestart("muffleWarning")
        })
      req(p)
      state$set_project(p, view = "project")
      studio_toast(session, sprintf("Opened project \"%s\".", p@name), "success")
    })

    # ---- dashboard: every project in the workspace ----
    projects <- reactive({
      state$rv$workspace   # refreshed after each autosave or delete
      d <- workspace_list()
      pid <- state$rv$project_id
      # The open project is listed at once (before its first autosave, or when
      # the workspace is off), so it can always be exported.
      if (!is.null(pid) && !pid %in% d$id && state$has_data()) {
        meta <- c(list(id = pid, saved_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")),
                  project_summary(isolate(state$project())))
        d <- rbind(summary_row(meta), d)
      }
      d
    })

    # The project to export: the open one is taken from memory (so exports
    # include the latest edits and reuse its results), others from the workspace.
    export_source <- function(pid) {
      open_now <- identical(isolate(state$rv$project_id), pid) && state$has_data()
      if (open_now) list(project = isolate(state$project()), cache = state$cache)
      else list(project = workspace_load(pid), cache = NULL)
    }

    # Every export is made from a project's row, so each listed project gets its
    # own download handlers.
    observe({
      d <- projects()
      lapply(seq_len(nrow(d)), function(i) {
        pid <- d$id[[i]]
        base <- slugify(d$name[[i]])
        if (!nzchar(base)) base <- "project"
        handler <- function(file_name, write) {
          downloadHandler(
            filename = function() file_name,
            content = function(file) {
              src <- export_source(pid)
              write(src$project, file, src$cache)
            })
        }
        md <- function(format) function(p, f, cache) write_markdown_zip(p, f, format, cache)
        output[[paste0("folder_", pid)]] <- handler(paste0(base, ".zip"),
          function(p, f, cache) write_project_folder_zip(p, f, "qmd", cache))
        output[[paste0("report_", pid)]] <- handler(paste0(base, "-report.html"), write_report)
        output[[paste0("qmd_", pid)]] <- handler(paste0(base, "-qmd.zip"), md("qmd"))
        output[[paste0("rmd_", pid)]] <- handler(paste0(base, "-rmd.zip"), md("rmd"))
        output[[paste0("md_", pid)]] <- handler(paste0(base, "-md.zip"), md("md"))
        output[[paste0("data_", pid)]] <- handler(paste0(slugify(d$data_name[[i]]), ".csv"),
          function(p, f, cache) write_data_csv(p, f))
        output[[paste0("file_", pid)]] <- handler(paste0(base, ".ssproj"),
          function(p, f, cache) save_project(p, f))
      })
    })

    observeEvent(input$view_code, {
      code <- tryCatch({
        src <- export_source(input$view_code)
        build_script(src$project, cache = src$cache)
      }, error = function(e) {
        studio_toast(session, conditionMessage(e), "error")
        NULL
      })
      if (!is.null(code)) session$sendCustomMessage("studio:code", list(title = "R code", code = code))
    })

    # Search and sort are static inputs, shown only when there are projects.
    output$has_projects <- reactive(nrow(projects()) > 0L)
    outputOptions(output, "has_projects", suspendWhenHidden = FALSE)

    # Totals cover all projects, whatever the search says.
    output$stats <- renderUI({
      d <- projects()
      if (nrow(d)) landing_stats(workspace_totals(d))
    })

    output$projects <- renderUI({
      d <- projects()
      if (!nrow(d)) return(landing_empty())
      shown <- workspace_filter(d, input$query, input$sort %||% "recent")
      if (!nrow(shown)) {
        return(p(class = "muted no-match", "No project matches your search."))
      }
      landing_project_table(shown, session$ns, current = state$rv$project_id)
    })

    observeEvent(input$open_project, open_workspace_project(session, state, input$open_project))

    observeEvent(input$delete_project, {
      id <- input$delete_project
      if (identical(id, state$rv$project_id)) return()
      workspace_delete(id)
      state$workspace_changed()
      studio_toast(session, "Project deleted.", "success")
    })
  })
}

# Open a project of the workspace and go to its analyses.
open_workspace_project <- function(session, state, id) {
  p <- withCallingHandlers(
    tryCatch(workspace_load(id), error = function(e) {
      studio_toast(session, conditionMessage(e), "error")
      NULL
    }),
    warning = function(w) {
      studio_toast(session, conditionMessage(w), "warn")
      invokeRestart("muffleWarning")
    })
  req(p)
  if (identical(id, isolate(state$rv$project_id)) && state$has_data()) {
    state$go("project")   # already open: keep the unsaved view state
  } else {
    state$set_project(p, view = "project", id = id)
  }
}
