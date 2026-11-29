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
        m <- project_summary(isolate(state$project()))
        d <- rbind(data.frame(id = pid, name = m$name, data_name = m$data_name, rows = m$rows,
                              cols = m$cols, chapters = m$chapters, analyses = m$analyses,
                              notes = m$notes, saved_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"),
                              stringsAsFactors = FALSE), d)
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

    # Every export is made from a project card, so each listed project gets its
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

    output$projects <- renderUI({
      d <- projects()
      if (!nrow(d)) {
        return(div(class = "projects",
          div(class = "projects-head", h2("Your projects")),
          studio_card(class = "empty-projects",
            studio_icon("folder", 28),
            h3("No projects yet"),
            p(class = "muted", "Start with a new project: name it, add your data, and it shows up here."),
            tags$button(type = "button", class = "btn btn-primary", `data-set-input` = "studio_nav",
                        `data-value` = "new", studio_icon("plus", 16), "New project"))))
      }
      current <- state$rv$project_id
      div(class = "projects",
        div(class = "projects-head",
          h2("Your projects"),
          span(class = "muted", title = paste("Saved in", workspace_dir(create = FALSE) %||% ""),
               sprintf("%d %s, saved automatically", nrow(d), if (nrow(d) == 1L) "project" else "projects")),
          tags$button(type = "button", class = "btn btn-primary btn-sm", `data-set-input` = "studio_nav",
                      `data-value` = "new", studio_icon("plus", 16), "New project")),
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
                downloadLink(session$ns(paste0("folder_", r$id)), class = "btn btn-secondary btn-sm",
                             title = "Download a folder with the R code, the prepared data (.RData) and the report",
                             label = tagList(studio_icon("save", 16), "Save")),
                landing_export_menu(session$ns, r$id),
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
  })
}
