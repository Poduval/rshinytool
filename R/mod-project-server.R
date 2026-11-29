# ==== Project workspace: server ====
# Chapters, the active chapter's filter and its items. Every edit goes through
# `state$update()` with the pure `project_*` helpers (project-model.R).

# Operators offered for a column type, as c(label = op).
filter_op_choices <- function(type) {
  miss <- c("is missing" = "is_na", "is not missing" = "not_na")
  if (type == "numeric") {
    c("=" = "==", "\u2260" = "!=", "<" = "<", "\u2264" = "<=", ">" = ">", "\u2265" = ">=", missing)
  } else {
    c("is" = "==", "is not" = "!=", "is one of" = "in", "is not one of" = "not_in", miss)
  }
}

mod_project_server <- function(id, state) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns

    # the active chapter (re-read whenever the project changes)
    chapter <- reactive({
      req(state$has_data(), state$active())
      ch <- tryCatch(project_get_chapter(state$project(), state$active()),
                     error = function(e) NULL)
      req(ch)
      ch
    })
    edit_chapter <- function(fn) {
      cid <- state$active()
      state$update(function(p) fn(p, cid))
    }

    output$title <- renderText(if (state$has_data()) state$project()@name else "Project")
    output$subtitle <- renderText({
      d <- state$data()
      sprintf("Data: %s (%s rows, %d columns). Chapters group analyses and share a row filter.",
              state$project()@data_name, format(nrow(d), big.mark = ","), ncol(d))
    })

    # -- outline ---------------------------------------------------------------
    output$outline <- renderUI({
      p <- state$project()
      req(p)
      act <- state$active()
      tagList(lapply(p@chapters, function(ch) {
        n <- length(ch@items)
        tags$button(type = "button", class = if (identical(ch@id, act)) "outline-item is-active" else "outline-item",
                    `data-set-input` = ns("select_chapter"), `data-value` = ch@id,
                    span(class = "ol-title", ch@title),
                    span(class = "ol-meta", sprintf("%d item%s", n, if (n == 1L) "" else "s"),
                         if (length(ch@filter@conditions)) " \u00b7 filtered"))
      }))
    })
    observeEvent(input$select_chapter, state$set_active(input$select_chapter))

    observeEvent(input$chapter_add, {
      state$update(function(p) project_add_chapter(p, paste("Chapter", length(p@chapters) + 1L)))
      state$set_active(state$project()@chapters[[length(state$project()@chapters)]]@id)
    })
    observeEvent(input$chapter_dup, {
      cid <- state$active()
      idx <- chapter_index(state$project(), cid)
      state$update(function(p) project_duplicate_chapter(p, cid))
      state$set_active(state$project()@chapters[[idx + 1L]]@id)
      studio_toast(session, "Chapter duplicated. Change its filter to compare another subset.", "success")
    })
    observeEvent(input$chapter_del, {
      cid <- state$active()
      idx <- chapter_index(state$project(), cid)
      state$update(function(p) project_remove_chapter(p, cid))
      ids <- vapply(state$project()@chapters, function(ch) ch@id, character(1))
      state$set_active(ids[[min(idx, length(ids))]])
    })

    # -- chapter title (only re-rendered when the active chapter changes) ------
    output$chapter_head <- renderUI({
      cid <- state$active()
      req(cid)
      ch <- isolate(project_get_chapter(state$project(), cid))
      textInput(ns("chapter_title"), NULL, value = ch@title, width = "100%")
    })
    observeEvent(input$chapter_title, {
      title <- trimws(input$chapter_title)
      req(nzchar(title))
      if (!identical(title, chapter()@title)) {
        edit_chapter(function(p, cid) project_set_chapter(p, cid, title = title))
      }
    })

    # -- filter ------------------------------------------------------------------
    output$row_count <- renderText({
      cd <- state$chapter_data()
      if (length(cd$problems)) return("")
      sprintf("%s of %s rows", format(cd$n_kept, big.mark = ","), format(cd$n_total, big.mark = ","))
    })
    output$filter_chips <- renderUI({
      ch <- chapter()
      cd <- state$chapter_data()
      conds <- ch@filter@conditions
      tagList(
        if (!length(conds)) p(class = "muted", "No filter: all rows are used."),
        if (length(conds)) div(class = "filter-chips",
          lapply(seq_along(conds), function(i) {
            span(class = "fchip", describe_filter(Filter(list(conds[[i]]))),
                 tags$button(type = "button", `aria-label` = "Remove filter", `data-set-input` = ns("filter_remove"),
                             `data-value` = i, HTML("&times;")))
          })),
        if (length(cd$problems)) div(class = "callout callout-warn", studio_icon("alert", 18),
                                     p(paste(cd$problems, collapse = " "))),
        if (!length(cd$problems) && cd$n_kept == 0L) {
          div(class = "callout callout-warn", studio_icon("alert", 18), p("No rows match this filter."))
        })
    })
    output$f_col_ui <- renderUI({
      selectInput(ns("f_col"), "Variable", choices = names(state$data()), selectize = FALSE)
    })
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
      if (detect_type(x) == "numeric") {
        numericInput(ns("f_val"), "Value", value = NA)
      } else {
        multi <- op %in% c("in", "not_in")
        selectInput(ns("f_val"), if (multi) "Values" else "Value", choices = levels(x),
                    multiple = multi, selectize = FALSE, size = if (multi) min(6L, nlevels(x)))
      }
    })
    observeEvent(input$f_add, {
      col <- input$f_col
      op <- input$f_op
      req(col, op)
      val <- if (op %in% .filter_ops_no_value) NULL else input$f_val
      cond <- FilterCondition(col, op, val)
      problems <- filter_problems(Filter(list(cond)), state$data())
      if (length(problems)) {
        studio_toast(session, problems[[1L]], "warn")
        return()
      }
      f <- chapter()@filter
      f@conditions <- c(f@conditions, list(cond))
      edit_chapter(function(p, cid) project_set_chapter(p, cid, filter = f))
    })
    observeEvent(input$filter_remove, {
      i <- suppressWarnings(as.integer(input$filter_remove))
      f <- chapter()@filter
      req(!is.na(i), i >= 1L, i <= length(f@conditions))
      f@conditions <- f@conditions[-i]
      edit_chapter(function(p, cid) project_set_chapter(p, cid, filter = f))
    })
    observeEvent(input$f_combine, {
      f <- chapter()@filter
      if (!identical(f@combine, input$f_combine)) {
        f@combine <- input$f_combine
        edit_chapter(function(p, cid) project_set_chapter(p, cid, filter = f))
      }
    })
    observeEvent(state$active(), {
      updateRadioButtons(session, "f_combine", selected = isolate(chapter()@filter@combine))
    })

    # -- items ---------------------------------------------------------------
    resolved <- reactive({
      ch <- chapter()
      p <- state$project()
      lapply(ch@items, function(it) {
        list(item = it, res = resolve_item(p, ch@id, it@id, state$cache, base = state$data()))
      })
    })

    # plots and downloads of every shown result, one output id set per item
    observe({
      lapply(resolved(), function(x) {
        if (x$res$status != "ok") return()
        popts <- x$item@popts
        wizard_register_outputs(output, get_analysis(x$item@analysis_id), x$res$result,
                                function() popts, prefix = paste0(x$item@id, "_"))
      })
    })

    output$items <- renderUI({
      xs <- resolved()
      if (!length(xs)) {
        return(empty_state("chart", "Nothing in this chapter yet",
                           "Add an analysis, or write a note to keep with your results."))
      }
      tagList(lapply(xs, function(x) item_card(x$item, x$res, ns)))
    })
    observeEvent(input$item_edit, {
      state$open_item(state$active(), input$item_edit)
    })
    observeEvent(input$item_remove, {
      iid <- input$item_remove
      edit_chapter(function(p, cid) project_remove_item(p, cid, iid))
    })
    observeEvent(input$note_add, {
      text <- trimws(input$note_text)
      req(nzchar(text))
      edit_chapter(function(p, cid) project_add_item(p, cid, Item("note", text = text)))
      updateTextAreaInput(session, "note_text", value = "")
    })
  })
}

# One item of a chapter: header (title, remove) and its result or problem.
item_card <- function(item, res, ns) {
  is_note <- item@type == "note"
  analysis <- if (!is_note) get_analysis(item@analysis_id)
  title <- if (nzchar(item@title)) item@title else if (is_note) "Note" else
    if (is.null(analysis)) item@analysis_id else analysis@title
  body <- switch(res$status,
    ok = result_body_ui(res$result, ns, prefix = paste0(item@id, "_")),
    note = p(class = "note-text", item@text),
    incomplete = , filter_error = , empty = , error = div(class = "callout callout-warn", studio_icon("alert", 18),
      div(strong(if (res$status == "error") "This analysis could not be run." else "This item needs attention."),
          tags$ul(lapply(res$problems, tags$li)))))
  div(class = paste("item-card", if (is_note) "is-note"),
    div(class = "item-head",
      div(class = "item-title", if (!is_note && !is.null(analysis)) div(class = "analysis-icon small", studio_icon(analysis@icon, 18)),
          h2(title)),
      div(class = "item-actions",
        if (!is_note && !is.null(analysis)) {
          tags$button(type = "button", class = "btn btn-secondary btn-sm", `data-set-input` = ns("item_edit"),
                      `data-value` = item@id, `aria-label` = paste("Edit", title), "Edit")
        },
        tags$button(type = "button", class = "icon-btn", `data-set-input` = ns("item_remove"),
                    `data-value` = item@id, `aria-label` = "Remove item", title = "Remove from chapter",
                    `data-confirm` = "Remove this item from the chapter?", studio_icon("trash", 16)))),
    body)
}
