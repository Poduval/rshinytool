# ==== Reusable UI building blocks ====

#' Card container.
#' @noRd
studio_card <- function(..., title = NULL, subtitle = NULL, class = NULL) {
  div(class = paste("card", class),
      if (!is.null(title)) div(class = "card-head", h3(title),
                               if (!is.null(subtitle)) p(class = "muted", subtitle)),
      div(class = "card-body", ...))
}

#' Headline number tile.
#' @noRd
kpi_tile <- function(label, value, hint = NULL, icon = "table") {
  div(class = "kpi",
      div(class = "kpi-icon", studio_icon(icon, 18)),
      div(class = "kpi-text",
          span(class = "kpi-label", label),
          span(class = "kpi-value", value),
          if (!is.null(hint)) span(class = "kpi-hint", hint)))
}

#' Draggable variable chip (numeric `#` or categorical `Aa` glyph).
#' @noRd
var_chip <- function(name, type, removable = FALSE) {
  div(class = paste("chip", type), draggable = if (!removable) "true",
      tabindex = "0", role = "button", `data-var` = name, `data-type` = type,
      title = paste0(name, " (", type, ")"),
      span(class = "chip-glyph", if (type == "numeric") "#" else "Aa"),
      span(class = "chip-name", name),
      span(class = "chip-type", type),
      if (removable) tags$button(type = "button", class = "chip-remove",
                                 `aria-label` = paste("Remove", name), HTML("&times;")))
}

#' A drop target for variables.
#' @noRd
role_slot <- function(spec) {
  accepts <- spec@accepts
  hint_txt <- switch(accepts, numeric = "numeric", categorical = "categorical", "any type")
  div(class = "role-slot", tabindex = "0", role = "group",
      `data-role` = spec@name, `data-accepts` = accepts,
      `data-multiple` = tolower(as.character(spec@multiple)),
      `aria-label` = paste(spec@label, "drop zone"),
      div(class = "slot-head",
          span(class = "slot-label", spec@label),
          if (spec@required) span(class = "badge badge-req", "required")
          else span(class = "badge", "optional"),
          span(class = "badge badge-type", hint_txt,
               if (spec@multiple) " \u00b7 several")),
      div(class = "slot-drop",
          span(class = "slot-placeholder", "Drag a variable here or click one, then click here"),
          div(class = "slot-chips")),
      if (nzchar(spec@hint)) p(class = "slot-hint", spec@hint))
}

#' Wizard step indicator; JS keeps the active/done classes in sync.
#' @noRd
stepper_ui <- function(step_input, labels) {
  tags$ol(class = "stepper", `aria-label` = "Progress",
          lapply(seq_along(labels), function(i) {
            tags$li(class = if (i == 1) "step is-active" else "step", `data-step` = i,
                    tags$button(type = "button", `data-set-input` = step_input,
                                `data-value` = i,
                                span(class = "step-num", i),
                                span(class = "step-label", labels[[i]])))
          }))
}

#' Friendly empty / error placeholder.
#' @noRd
empty_state <- function(icon, title, text = NULL, class = NULL) {
  div(class = paste("empty", class), studio_icon(icon, 34), h3(title),
      if (!is.null(text)) p(text))
}

#' Format one cell of a results table.
#' @noRd
fmt_cell <- function(x) {
  if (is.na(x)) return("")
  if (is.numeric(x)) {
    if (x == round(x) && abs(x) < 1e9) format(x, scientific = FALSE, trim = TRUE)
    else format(signif(x, 6), scientific = FALSE, trim = TRUE, drop0trailing = TRUE)
  } else as.character(x)
}

#' Data frame -> styled HTML table (numbers right-aligned, scrollable).
#' @param max_rows Rows displayed; the CSV download keeps all rows.
#' @noRd
results_table <- function(df, max_rows = 100L, class = NULL) {
  shown <- utils::head(df, max_rows)
  num <- vapply(shown, is.numeric, logical(1))
  head <- tags$tr(lapply(seq_along(shown), function(j) {
    tags$th(class = if (num[j]) "num", names(shown)[j])
  }))
  body <- lapply(seq_len(nrow(shown)), function(i) {
    tags$tr(lapply(seq_along(shown), function(j) {
      v <- shown[[j]][i]
      tags$td(class = if (num[j]) "num", if (is.factor(v)) as.character(v) else fmt_cell(v))
    }))
  })
  div(class = paste("table-wrap", class),
      tags$table(class = "data-table", tags$thead(head), tags$tbody(body)),
      if (nrow(df) > max_rows) {
        p(class = "table-note", sprintf("Showing %d of %d rows.", max_rows, nrow(df)))
      })
}

#' Send a toast notification to the browser.
#' @noRd
studio_toast <- function(session, message, type = c("info", "success", "warn", "error")) {
  session$sendCustomMessage("studio:toast", list(message = message, type = match.arg(type)))
}

#' Turn a label into a file-name friendly slug.
#' @noRd
slugify <- function(x) gsub("(^-|-$)", "", gsub("[^a-z0-9]+", "-", tolower(x)))
