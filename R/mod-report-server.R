# ==== Report preview: server ====
# Draws report_blocks() and edits the user's own text in place: project title,
# introduction, closing remarks, chapter titles, headings and notes. There is
# no control for anything R computed. One editor is open at a time, and the
# other controls are hidden while it is, so typed text is not redrawn away.
#
# Every control sends `act` as "verb|target|chapter|item":
#   edit|title, edit|intro, edit|closing, edit|chapter|c1, edit|item|c1|i2
#   add|note|c1|0 (at the start) or add|note|c1|i2 (after that item)
#   up|chapter|c1, down|item|c1|i2, remove|intro, remove|item|c1|i2

mod_report_server <- function(id, state) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns
    editing <- reactiveVal(NULL)   # list(target =, chapter =, item =) or NULL
    observeEvent(state$rv$reset, editing(NULL))

    blocks <- reactive({
      req(state$has_data())
      report_blocks(state$project(), state$cache)
    })

    output$paper <- renderUI({
      req(state$has_data(), state$rv$view == "report", cancelOutput = TRUE)
      report_preview(blocks(), state$project(), editing(), ns)
    })

    observeEvent(input$act, {
      parts <- strsplit(input$act, "|", fixed = TRUE)[[1L]]
      req(length(parts) >= 2L)
      verb <- parts[[1L]]
      at <- list(target = parts[[2L]], chapter = parts[3L], item = parts[4L])
      if (verb %in% c("edit", "add")) {
        editing(at)
        return()
      }
      # a control can be stale (its item already gone): then nothing happens
      change <- switch(verb,
        up = , down = {
          by <- if (verb == "up") -1L else 1L
          if (at$target == "chapter") function(p) project_move_chapter(p, at$chapter, by)
          else function(p) project_move_item(p, at$chapter, at$item, by)
        },
        remove = if (at$target == "item") function(p) project_remove_item(p, at$chapter, at$item)
          else if (at$target %in% c("intro", "closing")) function(p) project_set_text(p, at$target, ""))
      req(change)
      new <- tryCatch(change(state$project()), error = function(e) NULL)
      req(new)
      state$update(function(p) new)
    })

    observeEvent(input$cancel, editing(NULL))
    observeEvent(input$save, {
      at <- editing()
      req(at)
      heading <- trimws(gsub("[\r\n]+", " ", input$ed_title %||% ""))
      text <- trimws(input$ed_text %||% "")
      refuse <- function(message) studio_toast(session, message, "warn")
      change <- switch(at$target,
        title = , chapter = {
          if (!nzchar(heading)) return(refuse("A title cannot be empty."))
          if (at$target == "title") function(p) project_set_text(p, "name", heading)
          else function(p) project_set_chapter(p, at$chapter, title = heading)
        },
        intro = , closing = function(p) project_set_text(p, at$target, text),
        note = {
          if (!nzchar(text)) return(refuse("Write something first, or cancel."))
          function(p) project_add_item(p, at$chapter, Item("note", title = heading, text = text),
                                       after = at$item)
        },
        item = {
          item <- tryCatch(project_get_item(state$project(), at$chapter, at$item), error = function(e) NULL)
          req(item)
          if (!nzchar(text) && item@type == "note") return(refuse("A note cannot be empty. Remove it instead."))
          function(p) project_update_item(p, at$chapter, at$item, title = heading, text = text)
        })
      req(change)
      new <- tryCatch(change(state$project()), error = function(e) NULL)
      req(new)
      editing(NULL)
      state$update(function(p) new)
    })

    # -- export the previewed project ----------------------------------------
    file_name <- function(suffix) {
      base <- slugify(state$project()@name)
      paste0(if (nzchar(base)) base else "project", suffix)
    }
    output$dl_report <- downloadHandler(
      filename = function() file_name("-report.html"),
      content = function(file) write_report(state$project(), file, state$cache))
    lapply(c("qmd", "rmd", "md"), function(format) {
      output[[paste0("dl_", format)]] <- downloadHandler(
        filename = function() file_name(paste0("-", format, ".zip")),
        content = function(file) write_markdown_zip(state$project(), file, format, state$cache))
    })
  })
}

# ---- rendering ------------------------------------------------------------

# One control; `value` is the `act` it sends.
report_button <- function(ns, value, label, icon = NULL, disabled = FALSE, confirm = NULL) {
  tags$button(type = "button", class = if (is.null(icon)) "rtool" else "rtool rtool-icon",
              `data-set-input` = ns("act"), `data-value` = value, title = label, `aria-label` = label,
              `data-confirm` = confirm, disabled = if (disabled) "disabled",
              if (is.null(icon)) label else studio_icon(icon, 15))
}

# The controls of one block; NULL when the block has none (locked).
report_tools <- function(block, project, ns) {
  btn <- function(...) report_button(ns, ...)
  cid <- block$chapter_id
  iid <- block$item_id
  move <- function(target, ids, pos, what) {
    value <- function(verb) paste(c(verb, target, ids), collapse = "|")
    n <- if (target == "chapter") length(project@chapters) else
      length(project_get_chapter(project, cid)@items)
    list(btn(value("up"), paste("Move", what, "up"), "up", disabled = pos == 1L),
         btn(value("down"), paste("Move", what, "down"), "down", disabled = pos == n))
  }
  section <- function(kind, name) {
    if (is.null(block$content)) return(btn(paste0("edit|", kind), paste("+ Add", name)))
    list(btn(paste0("edit|", kind), paste("Edit", name)),
         btn(paste0("remove|", kind), paste("Remove", name), "trash",
             confirm = sprintf("Remove the %s?", name)))
  }
  switch(block$kind,
    title = btn("edit|title", "Edit title"),
    intro = section("intro", "introduction"),
    closing = section("closing", "closing remarks"),
    chapter = list(
      btn(paste("edit|chapter", cid, sep = "|"), "Edit chapter title"),
      btn(paste("add|note", cid, "0", sep = "|"), "+ Note here"),
      move("chapter", cid, chapter_index(project, cid), "chapter")),
    note = , analysis = {
      pos <- item_index(project_get_chapter(project, cid), iid)
      list(
        btn(paste("edit|item", cid, iid, sep = "|"),
            if (block$kind == "note") "Edit note" else "Edit heading and notes"),
        btn(paste("add|note", cid, iid, sep = "|"), "+ Note below"),
        move("item", c(cid, iid), pos, block$kind),
        if (block$kind == "note") {
          btn(paste("remove|item", cid, iid, sep = "|"), "Remove note", "trash",
              confirm = "Remove this note?")
        })
    })
}

# The open editor. A heading field, a Markdown field, or both.
report_editor <- function(at, project, ns) {
  heading <- NULL   # list(label, value, placeholder)
  text <- NULL      # list(label, value)
  if (at$target == "title") heading <- list("Report title", project@name)
  if (at$target == "chapter") {
    heading <- list("Chapter title", project_get_chapter(project, at$chapter)@title)
  }
  if (at$target == "intro") text <- list("Introduction", project@intro)
  if (at$target == "closing") text <- list("Closing remarks", project@closing)
  if (at$target == "note") {
    heading <- list("Heading (optional)", "")
    text <- list("Note", "")
  }
  if (at$target == "item") {
    item <- project_get_item(project, at$chapter, at$item)
    analysis <- if (item@type == "analysis") get_analysis(item@analysis_id)
    heading <- list("Heading (optional)", item@title, if (!is.null(analysis)) analysis@title)
    text <- list(if (item@type == "note") "Note" else "Your notes on these results", item@text)
  }
  div(class = "redit",
    if (!is.null(heading)) {
      textInput(ns("ed_title"), heading[[1L]], value = heading[[2L]], width = "100%",
                placeholder = if (length(heading) > 2L) heading[[3L]])
    },
    if (!is.null(text)) tagList(
      textAreaInput(ns("ed_text"), text[[1L]], value = text[[2L]], rows = 8, width = "100%"),
      p(class = "redit-hint", "Markdown: **bold**, *italic*, # heading, - list, [link](https://...), | table |")),
    div(class = "redit-actions",
      actionButton(ns("save"), "Save", class = "btn btn-primary btn-sm"),
      actionButton(ns("cancel"), "Cancel", class = "btn btn-secondary btn-sm")))
}

# All blocks with their controls, or with the one open editor.
report_preview <- function(blocks, project, editing, ns) {
  # an editor whose chapter or item has gone is ignored
  editor <- if (!is.null(editing)) tryCatch(report_editor(editing, project, ns), error = function(e) NULL)
  if (is.null(editor)) editing <- NULL

  # does the open editor replace / follow this block?
  is_here <- function(b) {
    if (is.null(editing)) return(FALSE)
    switch(editing$target,
      title = , intro = , closing = b$kind == editing$target,
      chapter = b$kind == "chapter" && identical(b$chapter_id, editing$chapter),
      item = identical(b$item_id, editing$item),
      note = identical(b$chapter_id, editing$chapter) &&
        if (identical(editing$item, "0")) b$kind == "chapter" else identical(b$item_id, editing$item),
      FALSE)
  }

  div(class = "report", lapply(blocks, function(b) {
    here <- is_here(b)
    locked <- b$kind %in% c("family", "appendix")
    tools <- if (is.null(editing) && !locked) report_tools(b, project, ns)
    div(class = paste0("rblock rblock-", b$kind, if (locked) " is-locked"),
      if (!is.null(tools)) div(class = "rtools", tools),
      if (locked) div(class = "rlocked", "Generated by R, locked"),
      b$content,
      if (here) editor)
  }))
}
