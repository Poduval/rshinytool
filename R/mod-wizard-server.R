# ==== Generic wizard: server ====
# Roles, validation, stepper and running the analysis. Results rendering lives
# in mod-wizard-results.R.

mod_wizard_server <- function(id, analysis, state) {
  force(analysis)
  moduleServer(id, function(input, output, session) {
    ns <- session$ns
    data <- state$data                 # typed data, for the variables pane
    chapter_rows <- state$chapter_data # active chapter's rows, for validating

    # -- variables pane ------------------------------------------------------
    output$vars <- renderUI({
      if (!state$has_data()) return(empty_state("database", "No data yet", "Load a dataset first."))
      d <- data()
      tagList(lapply(names(d), function(nm) var_chip(nm, detect_type(d[[nm]]))))
    })

    # -- roles & validation --------------------------------------------------
    roles <- reactive({
      raw <- input$roles
      out <- lapply(analysis@roles, function(spec) as.character(unlist(raw[[spec@name]])))
      stats::setNames(out, vapply(analysis@roles, function(s) s@name, character(1)))
    })
    issues <- reactive({
      if (!state$has_data()) return("Load a dataset first.")
      cd <- chapter_rows()
      if (length(cd$problems)) {
        return(paste("The chapter filter cannot be applied:", cd$problems))
      }
      if (cd$n_kept == 0L) {
        return("The chapter filter leaves no rows. Change the filter in the project first.")
      }
      validate_roles(analysis, roles(), cd$data)
    })
    output$issues <- renderUI({
      msgs <- issues()
      if (!length(msgs) || is.null(input$roles)) return(NULL)
      div(class = "callout callout-warn", role = "status", studio_icon("alert", 18),
          tags$ul(lapply(msgs, tags$li)))
    })

    # -- options -------------------------------------------------------------
    collect <- function(prefix) {
      all <- reactiveValuesToList(input)
      keep <- all[startsWith(names(all), prefix)]
      stats::setNames(keep, substring(names(keep), nchar(prefix) + 1L))
    }
    popts <- reactive(collect("popt_"))

    # "About this method": follows the selected options. Kept in a reactiveVal
    # so the box (and any opened documentation) only redraws when it changes.
    help_entries <- reactive(analysis@method_help(collect("opt_"), roles()))
    help_shown <- reactiveVal(list())
    observe({
      entries <- help_entries()
      if (!identical(entries, isolate(help_shown()))) help_shown(entries)
    })
    output$method_help <- renderUI(method_help_ui(help_shown()))

    # -- stepper -------------------------------------------------------------
    step <- reactiveVal(1L)
    run_state <- reactiveVal(list(status = "idle"))
    set_step <- function(n) {
      step(n)
      session$sendCustomMessage("studio:step", list(root = ns("root"), step = n))
    }

    # The analysis becomes an item of the active chapter and is resolved like
    # any other item (project-resolve.R). Running again updates the same item.
    bound <- reactiveVal(NULL)  # list(chapter =, item =) of the item being edited
    item_exists <- function(p, b) {
      !is.null(b) && !is.null(tryCatch(project_get_item(p, b$chapter, b$item),
                                       error = function(e) NULL))
    }
    run_analysis <- function() {
      spec <- list(roles = roles(), opts = collect("opt_"), popts = popts())
      p <- state$rv$project
      b <- bound()
      if (item_exists(p, b)) {
        p <- do.call(project_update_item, c(list(p, b$chapter, b$item), spec))
      } else {
        cid <- state$rv$active
        p <- project_add_item(p, cid, do.call(Item, c(list("analysis", analysis@id), spec)))
        updateTextAreaInput(session, "comment", value = "") # a new item has no notes
        ch <- project_get_chapter(p, cid)
        b <- list(chapter = cid, item = ch@items[[length(ch@items)]]@id)
        bound(b)
      }
      state$update(function(old) p)
      res <- resolve_item(p, b$chapter, b$item, state$cache, base = state$rv$data)
      run_state(if (res$status == "ok") {
        list(status = "ok", result = res$result)
      } else {
        list(status = "error", message = paste(res$problems, collapse = " "))
      })
    }

    # Opening an existing item (project view -> Edit): refill the variable
    # slots and every option, then show its results.
    send_values <- function(prefix, vals) {
      for (nm in names(vals)) {
        v <- vals[[nm]]
        session$sendInputMessage(paste0(prefix, nm), list(value = if (is.null(v)) character() else v))
      }
    }
    observeEvent(state$rv$edit, {
      e <- state$rv$edit
      req(identical(e$analysis, analysis@id))
      p <- state$rv$project
      item <- tryCatch(project_get_item(p, e$chapter, e$item), error = function(err) NULL)
      req(item)
      bound(list(chapter = e$chapter, item = e$item))
      session$sendCustomMessage("studio:set-roles", list(root = ns("root"), roles = item@roles))
      send_values("opt_", item@opts)
      send_values("popt_", item@popts)
      updateTextAreaInput(session, "comment", value = item@text)
      res <- resolve_item(p, e$chapter, e$item, state$cache, base = state$rv$data)
      run_state(if (res$status == "ok") {
        list(status = "ok", result = res$result)
      } else {
        list(status = "error", message = paste(res$problems, collapse = " "))
      })
      set_step(if (res$status == "ok") 4L else 1L)
    })

    # keep the item's plot options in step with the controls on the results page
    popts_settled <- debounce(popts, 600)
    observeEvent(popts_settled(), {
      p <- state$rv$project
      b <- bound()
      if (item_exists(p, b) && !identical(project_get_item(p, b$chapter, b$item)@popts, popts_settled())) {
        state$update(function(old) project_update_item(old, b$chapter, b$item, popts = popts_settled()))
      }
    }, ignoreInit = TRUE)

    # notes on the results are stored on the item as they are typed
    observeEvent(input$comment, {
      p <- state$rv$project
      b <- bound()
      if (item_exists(p, b) && !identical(project_get_item(p, b$chapter, b$item)@text, input$comment)) {
        state$update(function(old) project_update_item(old, b$chapter, b$item, text = input$comment))
      }
    }, ignoreInit = TRUE)

    observeEvent(input$step_go, {
      go <- input$step_go
      cur <- step()
      target <- switch(go, `next` = cur + 1L, back = cur - 1L, suppressWarnings(as.integer(go)))
      if (is.na(target) || target < 1L || target > 4L || target > cur + 1L) return()
      if (target > cur) {
        if (length(issues())) {
          studio_toast(session, issues()[1], "warn")
          set_step(1L)
          return()
        }
        if (target == 4L) run_analysis()
      }
      set_step(target)
    })

    # start clean when the dataset, a type or the entry point changes (JS
    # clears the slots)
    observeEvent(state$rv$reset, {
      run_state(list(status = "idle"))
      bound(NULL)
      updateTextAreaInput(session, "comment", value = "")
      set_step(1L)
    }, ignoreInit = TRUE)

    # -- results (R/mod-wizard-results.R) ------------------------------------
    observeEvent(run_state(), {
      st <- run_state()
      if (st$status == "ok") wizard_register_outputs(output, analysis, st$result, popts)
    })
    output$results <- renderUI(wizard_results_ui(run_state(), session$ns))
  })
}
