# ==== Landing page: server ====

mod_landing_server <- function(id, state) {
  moduleServer(id, function(input, output, session) {
    load_file <- function(go) {
      f <- input$file
      req(f)
      df <- tryCatch(
        read_upload(f$datapath, sep = input$sep %||% "auto",
                    header = isTRUE(input$header), dec = input$dec %||% "."),
        error = function(e) {
          studio_toast(session, paste("Could not read the file:", conditionMessage(e)), "error")
          NULL
        })
      req(df)
      state$set_data(df, sub("\\.[^.]*$", "", f$name), go = go)
      studio_toast(session, sprintf("Loaded %s: %d rows, %d columns.", f$name, nrow(df), ncol(df)),
                   "success")
    }
    observeEvent(input$file, load_file(go = TRUE))
    observeEvent(list(input$sep, input$dec, input$header), {
      if (!is.null(input$file)) load_file(go = FALSE)
    }, ignoreInit = TRUE)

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
      workspace_list()
    })

    # One report download per listed project (the open one is taken from
    # memory, so the report always includes the latest edits).
    observe({
      ids <- projects()$id
      lapply(ids, function(pid) {
        output[[paste0("report_", pid)]] <- downloadHandler(
          filename = function() paste0(sub("-[0-9a-f]{8}$", "", pid), "-report.html"),
          content = function(file) {
            open_now <- identical(isolate(state$rv$project_id), pid) && state$has_data()
            p <- if (open_now) isolate(state$project()) else workspace_load(pid)
            write_report(p, file, cache = if (open_now) state$cache else NULL)
          })
      })
    })

    output$projects <- renderUI({
      d <- projects()
      if (!nrow(d)) return(NULL)
      current <- state$rv$project_id
      div(class = "projects",
        div(class = "projects-head",
          h2("Your projects"),
          span(class = "muted", title = paste("Saved in", workspace_dir(create = FALSE) %||% ""),
               sprintf("%d %s, saved automatically", nrow(d), if (nrow(d) == 1L) "project" else "projects"))),
        div(class = "project-grid",
          lapply(seq_len(nrow(d)), function(i) {
            r <- d[i, ]
            is_open <- identical(r$id, current)
            studio_card(class = paste("project-card", if (is_open) "is-open"),
              div(class = "project-card-top",
                h3(r$name),
                if (is_open) span(class = "badge-open", "Open now")),
              p(class = "muted", sprintf("%s \u00b7 %s rows \u00d7 %d columns",
                                         r$data_name, format(r$rows, big.mark = ","), r$cols)),
              p(class = "project-meta",
                sprintf("%d %s \u00b7 %d %s \u00b7 saved %s",
                        r$chapters, if (r$chapters == 1L) "chapter" else "chapters",
                        r$analyses, if (r$analyses == 1L) "analysis" else "analyses",
                        time_ago(r$saved_at))),
              div(class = "project-card-actions",
                tags$button(type = "button", class = "btn btn-primary btn-sm",
                            `data-set-input` = session$ns("open_project"), `data-value` = r$id,
                            if (is_open) "Continue" else "Open"),
                downloadLink(session$ns(paste0("report_", r$id)), class = "btn btn-secondary btn-sm",
                             label = tagList(studio_icon("download", 16), "Report")),
                if (!is_open) {
                  tags$button(type = "button", class = "icon-btn", `data-set-input` = session$ns("delete_project"),
                              `data-value` = r$id, `aria-label` = "Delete project", title = "Delete project",
                              `data-confirm` = sprintf("Delete \"%s\" from your projects? This cannot be undone.", r$name),
                              studio_icon("trash", 16))
                }))
          })))
    })

    observeEvent(input$open_project, {
      id <- input$open_project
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
    })

    observeEvent(input$delete_project, {
      id <- input$delete_project
      if (identical(id, state$rv$project_id)) return()
      workspace_delete(id)
      state$workspace_changed()
      studio_toast(session, "Project deleted.", "success")
    })

    samples <- sample_datasets()
    lapply(names(samples), function(nm) {
      observeEvent(input[[paste0("sample_", nm)]], {
        state$set_data(samples[[nm]]$data, nm)
        studio_toast(session, sprintf("Loaded sample data \"%s\".", nm), "success")
      })
    })
  })
}
