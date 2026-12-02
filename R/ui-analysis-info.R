# ==== UI: analysis info popup ====
# The (i) button in the wizard header and the <dialog> it opens. Content comes
# from `Analysis@info`; the open/close behaviour is in www/js/studio.js.

.info_sections <- c(
  method = "Methodology", use_when = "When to use it",
  assumptions = "Assumptions", tips = "Good to know"
)

#' The (i) button for one analysis; `NULL` when it has no info. Place it in
#' the title; the dialog itself comes from `analysis_info_dialog()` and must
#' sit outside headings (it would inherit their font size).
#' @param analysis An `Analysis`.
#' @param id Element id of the dialog (namespaced by the caller).
#' @noRd
analysis_info_button <- function(analysis, id) {
  if (!length(analysis@info)) return(NULL)
  tags$button(type = "button", class = "icon-btn info-btn", `data-info-open` = id,
              `aria-label` = paste("About", analysis@title), title = "About this analysis",
              studio_icon("info", 18))
}

#' The info dialog for one analysis; `NULL` when it has no info.
#' @noRd
analysis_info_dialog <- function(analysis, id) {
  info <- analysis@info
  if (!length(info)) return(NULL)
  section <- function(key) {
    items <- info[[key]]
    if (!length(items)) return(NULL)
    div(class = "info-section", h3(.info_sections[[key]]),
        if (length(items) == 1L) p(items) else tags$ul(lapply(items, tags$li)))
  }
  refs <- info$references
  tags$dialog(class = "info-dialog", id = id, `aria-label` = paste("About", analysis@title),
      div(class = "info-head",
          h2(analysis@title),
          tags$button(type = "button", class = "icon-btn", `data-info-close` = "",
                      `aria-label` = "Close", studio_icon("x", 18))),
      div(class = "info-body",
        if (length(info$about)) p(class = "info-about", info$about),
        lapply(names(.info_sections), section),
        if (length(refs)) div(class = "info-section", h3("References and further reading"),
          tags$ul(class = "info-refs", lapply(refs, function(r) {
            tags$li(tags$a(href = r$url, target = "_blank", rel = "noopener noreferrer", r$label))
          })))))
}

#' The "About this method" box of the options step.
#' @param entries What `Analysis@method_help` returned.
#' @return `NULL` when there is nothing to show.
#' @noRd
method_help_ui <- function(entries) {
  if (!length(entries)) return(NULL)
  doc <- function(f) {
    text <- r_doc_text(f[[2]], f[[1]])
    link <- .r_help(f[[2]], f[[1]])
    tags$details(class = "method-doc",
      tags$summary(sprintf("R documentation: %s() from the %s package", f[[2]], f[[1]])),
      if (is.null(text)) p(class = "muted", "The help for this function is not installed.")
      else tags$pre(text),
      tags$a(href = link$url, target = "_blank", rel = "noopener noreferrer", "Full help page online"))
  }
  studio_card(class = "method-help",
    lapply(entries, function(e) {
      div(class = "method-entry",
        div(class = "method-title", studio_icon("info", 18), h3(e$title)),
        p(e$about),
        h4("Check before relying on it"), tags$ul(lapply(e$check, tags$li)),
        h4("Reading the result"), p(e$read),
        lapply(e$functions, doc))
    }))
}
