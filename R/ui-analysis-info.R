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
