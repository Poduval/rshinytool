# ==== Generic wizard: server ====
# Roles, validation, stepper and running the analysis. Results rendering lives
# in mod-wizard-results.R.

mod_wizard_server <- function(id, analysis, state) {
  force(analysis)
  moduleServer(id, function(input, output, session) {
    ns <- session$ns
    data <- state$data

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
      validate_roles(analysis, roles(), data())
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

    # -- stepper -------------------------------------------------------------
    step <- reactiveVal(1L)
    run_state <- reactiveVal(list(status = "idle"))
    set_step <- function(n) {
      step(n)
      session$sendCustomMessage("studio:step", list(root = ns("root"), step = n))
    }

    run_analysis <- function() {
      opts <- collect("opt_")
      out <- tryCatch(
        list(status = "ok", result = analysis@run(data(), roles(), opts)),
        error = function(e) list(status = "error", message = conditionMessage(e)))
      run_state(out)
    }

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

    # reset when the dataset changes (JS clears the slots)
    observeEvent(list(state$rv$raw, state$rv$overrides), {
      run_state(list(status = "idle"))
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
