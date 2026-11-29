# ==== Data preparation: server ====
# Builds a `PrepStep` from the form, checks it against the current data
# (`prep_check_add()`), and adds or removes steps through `state$update_prep()`.

# "18, 30; 65" -> c(18, 30, 65); NA entries are kept so the check can refuse them.
parse_numbers <- function(text) {
  parts <- strsplit(trimws(text %||% ""), "[,; ]+")[[1L]]
  parts <- parts[nzchar(parts)]
  suppressWarnings(as.numeric(parts))
}

mod_data_prep_server <- function(id, state) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns
    cols_ui <- function(input_id, label, type = NULL) {
      d <- state$data()
      keep <- if (is.null(type)) names(d) else cols_of_type(d, type)
      labels <- vapply(keep, function(nm) paste0(nm, "  \u00b7  ", detect_type(d[[nm]])), character(1))
      selectInput(ns(input_id), label, choices = stats::setNames(keep, labels), selectize = FALSE)
    }

    # -- the steps so far ------------------------------------------------------
    output$steps <- renderUI({
      proj <- state$project()
      req(proj)
      if (!length(proj@steps)) {
        return(p(class = "muted", "No steps yet. The data is used as imported."))
      }
      bad <- project_prepared(proj)$problems
      tagList(
        tags$ol(class = "prep-steps", lapply(seq_along(proj@steps), function(i) {
          tags$li(span(class = "prep-text", describe_step(proj@steps[[i]])),
                  tags$button(type = "button", class = "icon-btn", `data-set-input` = ns("step_remove"),
                              `data-value` = i, `aria-label` = sprintf("Remove step %d", i),
                              title = "Remove this step",
                              `data-confirm` = "Remove this step? Later steps and analyses that use its columns may stop working.",
                              studio_icon("trash", 16)))
        })),
        lapply(bad, function(m) div(class = "callout callout-warn", studio_icon("alert", 18), p(m))))
    })
    observeEvent(input$step_remove, {
      i <- suppressWarnings(as.integer(input$step_remove))
      req(!is.na(i))
      state$update_prep(function(p) project_remove_step(p, i))
    })

    # -- form fields ------------------------------------------------------------
    output$c_left_ui <- renderUI(cols_ui("c_left", "Column", "numeric"))
    output$c_right_ui <- renderUI(cols_ui("c_right", "Column", "numeric"))
    output$t_col_ui <- renderUI(cols_ui("t_col", "Column", "numeric"))
    output$b_col_ui <- renderUI(cols_ui("b_col", "Column", "numeric"))
    output$m_col_ui <- renderUI(cols_ui("m_col", "Column", "categorical"))
    output$m_from_ui <- renderUI({
      col <- input$m_col
      req(col %in% names(state$data()))
      lv <- levels(state$data()[[col]])
      selectInput(ns("m_from"), "Categories to merge", choices = lv, multiple = TRUE,
                  selectize = FALSE, size = min(6L, max(2L, length(lv))))
    })
    output$k_cols_ui <- renderUI({
      d <- state$data()
      selectInput(ns("k_cols"), "Columns", choices = names(d), multiple = TRUE,
                  selectize = FALSE, size = min(8L, max(2L, ncol(d))))
    })
    output$f_col_ui <- renderUI(cols_ui("f_col", "Variable"))
    output$f_op_ui <- renderUI({
      col <- input$f_col
      req(col %in% names(state$data()))
      selectInput(ns("f_op"), "Condition", choices = filter_op_choices(detect_type(state$data()[[col]])),
                  selectize = FALSE)
    })
    output$f_val_ui <- renderUI({
      col <- input$f_col
      op <- input$f_op
      req(col %in% names(state$data()), op)
      if (op %in% .filter_ops_no_value) return(NULL)
      x <- state$data()[[col]]
      if (detect_type(x) == "numeric") return(numericInput(ns("f_val"), "Value", value = NA))
      multi <- op %in% c("in", "not_in")
      selectInput(ns("f_val"), if (multi) "Values" else "Value", choices = levels(x), multiple = multi,
                  selectize = FALSE, size = if (multi) min(6L, nlevels(x)))
    })

    # -- adding -----------------------------------------------------------------
    form_step <- function() {
      out <- trimws(input$out %||% "")
      switch(input$kind,
        compute = prep_compute(out, input$c_left, input$c_op,
                               if (input$c_right_kind == "column") input$c_right else input$c_value %||% NA_real_,
                               input$c_right_kind == "column"),
        transform = prep_transform(out, input$t_col, input$t_fn, input$t_digits %||% 0),
        bin = prep_bin(out, input$b_col, input$b_method, input$b_n %||% NA_real_,
                       if (input$b_method == "breaks") parse_numbers(input$b_breaks) else numeric()),
        merge = prep_merge(out, input$m_col, input$m_from %||% character(), trimws(input$m_to %||% "")),
        columns = prep_columns(input$k_cols %||% character(), input$k_mode),
        filter = {
          op <- input$f_op
          val <- if (op %in% .filter_ops_no_value) NULL else input$f_val
          prep_filter(Filter(list(FilterCondition(input$f_col, op, val))))
        })
    }
    observeEvent(input$add, {
      req(state$has_data(), input$kind)
      step <- tryCatch(form_step(), error = function(e) NULL)
      if (is.null(step)) {
        studio_toast(session, "Fill in the step first.", "warn")
        return()
      }
      p <- state$project()
      if (!step@type %in% c("filter", "columns") && !nzchar(step@output)) {
        step@output <- prep_default_name(step, project_data(p))
      }
      problems <- prep_check_add(p, step)
      if (length(problems)) {
        studio_toast(session, problems[[1L]], "warn")
        return()
      }
      state$update_prep(function(p) project_add_step(p, step))
      updateTextInput(session, "out", value = "")
      studio_toast(session, switch(step@type, filter = "Filter added.", columns = "Column filter added.",
        sprintf("Column \"%s\" added.", step@output)), "success")
    })
  })
}
