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
      # numbers are automatic (position in the project) and match the report;
      # the list is a drag-and-drop target (www/js/project.js)
      div(class = "outline-list", `data-reorder-input` = ns("chapter_reorder"),
        lapply(seq_along(p@chapters), function(i) {
          ch <- p@chapters[[i]]
          n <- length(ch@items)
          tags$button(type = "button", draggable = "true", `data-chapter-id` = ch@id,
                      class = if (identical(ch@id, act)) "outline-item is-active" else "outline-item",
                      `data-set-input` = ns("select_chapter"), `data-value` = ch@id,
                      title = "Drag to reorder. Double-click to rename.",
                      span(class = "ol-num", paste0(i, ".")),
                      span(class = "ol-title", ch@title),
                      span(class = "ol-meta", sprintf("%d item%s", n, if (n == 1L) "" else "s"),
                           if (length(ch@filter@conditions)) " \u00b7 filtered"))
        }))
    })
    observeEvent(input$chapter_reorder, {
      ids <- as.character(unlist(input$chapter_reorder))
      p <- tryCatch(project_reorder_chapters(state$project(), ids), error = function(e) NULL)
      if (!is.null(p)) state$update(function(old) project_reorder_chapters(old, ids))
    })
    output$chapter_num <- renderText({
      p <- state$project()
      ids <- vapply(p@chapters, function(ch) ch@id, character(1))
      pos <- match(state$active(), ids)
      req(!is.na(pos))
      sprintf("Chapter %d", pos)
    })
    observeEvent(input$select_chapter, state$set_active(input$select_chapter))

    observeEvent(input$chapter_add, {
      state$update(function(p) project_add_chapter(p, paste("Chapter", length(p@chapters) + 1L)))
      state$set_active(state$project()@chapters[[length(state$project()@chapters)]]@id)
    })
    output$chapter_move <- renderUI({
      p <- state$project()
      ids <- vapply(p@chapters, function(ch) ch@id, character(1))
      pos <- match(state$active(), ids)
      req(!is.na(pos))
      tagList(
        move_button(ns("chapter_move"), "up", "Move chapter up", disabled = pos == 1L),
        move_button(ns("chapter_move"), "down", "Move chapter down", disabled = pos == length(ids)))
    })
    observeEvent(input$chapter_move, {
      by <- c(up = -1L, down = 1L)[[input$chapter_move]]
      cid <- state$active()
      state$update(function(p) project_move_chapter(p, cid, by))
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
      state$rv$view   # the title may have been changed in the report preview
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
      d <- state$data()
      labels <- vapply(names(d), function(nm) paste0(nm, "  \u00b7  ", detect_type(d[[nm]])), character(1))
      selectInput(ns("f_col"), "Variable", choices = stats::setNames(names(d), labels), selectize = FALSE)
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

    # -- multiple testing across the chapter -----------------------------------
    family <- reactive(chapter_family(resolved()))
    output$family <- renderUI({
      fam <- family()
      if (nrow(fam) < 2L) return(NULL)
      studio_card(class = "family-card",
        div(class = "filter-head", studio_icon("alert", 16), h3("Multiple testing in this chapter")),
        div(class = "callout callout-warn", studio_icon("alert", 18), p(family_warning(fam))),
        selectInput(ns("family_adjust"), "p-value adjustment across the chapter",
                    choices = adjust_choices[adjust_choices != "none"],
                    selected = adjust_method(isolate(input$family_adjust) %||% "holm"),
                    selectize = FALSE),
        uiOutput(ns("family_table")))
    })
    output$family_table <- renderUI({
      fam <- family()
      req(nrow(fam) >= 2L)
      method <- adjust_method(input$family_adjust %||% "holm")
      adj <- family_adjust(fam, method)
      tagList(
        p(class = "muted", family_summary(adj, method)),
        results_table(family_display(adj), max_rows = 200L),
        p(class = "muted", "p-values from analyses that already adjust within themselves (several variables in one test) are listed unadjusted here."))
    })

    output$items <- renderUI({
      xs <- resolved()
      if (!length(xs)) {
        return(empty_state("chart", "Nothing in this chapter yet",
                           "Add an analysis, or write a note to keep with your results."))
      }
      tagList(lapply(seq_along(xs), function(i) {
        x <- xs[[i]]
        item_card(x$item, x$res, ns, pos = i, n = length(xs),
                  editing = identical(editing(), x$item@id), other_chapters = other_chapters())
      }))
    })

    # other chapters an item can be moved to, as list(id =, title =) entries
    other_chapters <- reactive({
      chs <- state$project()@chapters
      keep <- chs[vapply(chs, function(ch) !identical(ch@id, state$active()), logical(1))]
      lapply(keep, function(ch) list(id = ch@id, title = ch@title))
    })
    observeEvent(input$item_to_chapter, {
      parts <- strsplit(input$item_to_chapter, "|", fixed = TRUE)[[1]]
      req(length(parts) == 2L)
      target <- tryCatch(project_get_chapter(state$project(), parts[[2]]), error = function(e) NULL)
      req(target)
      edit_chapter(function(p, cid) project_move_item_to_chapter(p, cid, parts[[1]], target@id))
      studio_toast(session, sprintf("Moved to \"%s\". It now uses that chapter's rows.", target@title), "success")
    })

    # -- reorder and edit notes ---------------------------------------------
    observeEvent(input$item_move, {
      parts <- strsplit(input$item_move, "|", fixed = TRUE)[[1]]
      req(length(parts) == 2L, parts[[2]] %in% c("up", "down"))
      by <- c(up = -1L, down = 1L)[[parts[[2]]]]
      edit_chapter(function(p, cid) project_move_item(p, cid, parts[[1]], by))
    })
    editing <- reactiveVal(NULL)   # id of the item whose note text is being edited
    observeEvent(state$active(), editing(NULL))
    observeEvent(input$note_edit, editing(input$note_edit))
    observeEvent(input$note_cancel, editing(NULL))
    observeEvent(input$note_save, {
      iid <- editing()
      req(iid)
      text <- trimws(input$note_edit_text)
      # notes on an analysis may be cleared; a note item may not be empty
      if (!nzchar(text) && project_get_item(state$project(), state$active(), iid)@type == "note") {
        studio_toast(session, "A note cannot be empty. Remove it instead.", "warn")
        return()
      }
      heading <- input$note_edit_title
      edit_chapter(function(p, cid) {
        if (is.null(heading)) return(project_update_item(p, cid, iid, text = text))
        project_update_item(p, cid, iid, title = trimws(heading), text = text)
      })
      editing(NULL)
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

# Small arrow button; `value` is sent to `input_id` (item moves also carry the id).
move_button <- function(input_id, direction, label, disabled = FALSE, value = direction) {
  tags$button(type = "button", class = "icon-btn", `data-set-input` = input_id,
              `data-value` = value, `aria-label` = label, title = label,
              disabled = if (disabled) "disabled", studio_icon(direction, 16))
}

# One item of a chapter: header (title, move, edit, remove) and its result or
# problem. `pos`/`n` disable the arrows at the ends; `editing` swaps a note's
# text for an editor; `other_chapters` fills the "Move to" menu.
item_card <- function(item, res, ns, pos = 1L, n = 1L, editing = FALSE, other_chapters = list()) {
  is_note <- item@type == "note"
  analysis <- if (!is_note) get_analysis(item@analysis_id)
  title <- if (nzchar(item@title)) item@title else if (is_note) "Note" else
    if (is.null(analysis)) item@analysis_id else analysis@title
  body <- switch(res$status,
    ok = result_body_ui(res$result, ns, prefix = paste0(item@id, "_")),
    note = if (editing) note_editor(item, ns) else note_view(item@text),
    incomplete = , filter_error = , empty = , error = div(class = "callout callout-warn", studio_icon("alert", 18),
      div(strong(if (res$status == "error") "This analysis could not be run." else "This item needs attention."),
          tags$ul(lapply(res$problems, tags$li)))))
  div(class = paste("item-card", if (is_note) "is-note"),
    div(class = "item-head",
      div(class = "item-title", if (!is_note && !is.null(analysis)) div(class = "analysis-icon small", studio_icon(analysis@icon, 18)),
          h2(title)),
      div(class = "item-actions",
        move_button(ns("item_move"), "up", "Move up", disabled = pos == 1L,
                    value = paste0(item@id, "|up")),
        move_button(ns("item_move"), "down", "Move down", disabled = pos == n,
                    value = paste0(item@id, "|down")),
        if (length(other_chapters)) {
          tags$details(class = "move-menu",
            tags$summary(class = "btn btn-secondary btn-sm", "Move to\u2026"),
            div(class = "menu", lapply(other_chapters, function(ch) {
              tags$button(type = "button", `data-set-input` = ns("item_to_chapter"),
                          `data-value` = paste0(item@id, "|", ch$id), ch$title)
            })))
        },
        if (is_note && !editing) {
          tags$button(type = "button", class = "btn btn-secondary btn-sm", `data-set-input` = ns("note_edit"),
                      `data-value` = item@id, "Edit")
        },
        if (!is_note && !is.null(analysis)) {
          tags$button(type = "button", class = "btn btn-secondary btn-sm", `data-set-input` = ns("item_edit"),
                      `data-value` = item@id, `aria-label` = paste("Edit", title), "Edit")
        },
        tags$button(type = "button", class = "icon-btn", `data-set-input` = ns("item_remove"),
                    `data-value` = item@id, `aria-label` = "Remove item", title = "Remove from chapter",
                    `data-confirm` = "Remove this item from the chapter?", studio_icon("trash", 16)))),
    body,
    if (!is_note) item_comment(item, ns, editing))
}

# The user's Markdown, as it appears in the report.
note_view <- function(text) div(class = "note-md", HTML(note_html(text)))

note_editor <- function(item, ns, label = NULL) {
  div(class = "note-editor",
    textInput(ns("note_edit_title"), "Heading (optional)", value = item@title, width = "100%"),
    textAreaInput(ns("note_edit_text"), label, value = item@text, rows = 4, width = "100%"),
    div(class = "item-actions",
      actionButton(ns("note_save"), "Save note", class = "btn btn-primary btn-sm"),
      actionButton(ns("note_cancel"), "Cancel", class = "btn btn-secondary btn-sm")))
}

# The user's notes under an analysis (printed with it in the report).
item_comment <- function(item, ns, editing = FALSE) {
  if (editing) return(note_editor(item, ns, "Your notes on these results"))
  has <- nzchar(trimws(item@text))
  button <- tags$button(type = "button", class = "btn btn-secondary btn-sm", `data-set-input` = ns("note_edit"),
                        `data-value` = item@id, if (has) "Edit notes" else "Add notes")
  div(class = if (has) "item-comment" else "item-comment is-empty",
    if (has) tagList(h3("Your notes"), note_view(item@text)),
    button)
}
