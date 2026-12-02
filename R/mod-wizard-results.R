# ==== Generic wizard: results step ====
# Pure UI + output registration for an `AnalysisResult`; called by
# mod_wizard_server().

#' Register plot renderers and CSV/PNG download handlers for one result.
#' @param output The module's `output`.
#' @param analysis The `Analysis` being shown.
#' @param res The `AnalysisResult`.
#' @param popts Function (or reactive) returning the plot options list.
#' @param prefix Prepended to every output id, so several results can live in
#'   one module (the project view shows one per item).
#' @noRd
wizard_register_outputs <- function(output, analysis, res, popts, prefix = "") {
  for (i in seq_along(res@plots)) local({
    i <- i; fn <- res@plots[[i]]; nm <- names(res@plots)[i]
    output[[paste0(prefix, "plot_", i)]] <- renderPlot({
      tryCatch(fn(res, popts()), error = function(e) plot_message(conditionMessage(e)))
    }, res = 110, bg = "white")
    output[[paste0(prefix, "dl_plot_", i)]] <- downloadHandler(
      filename = function() paste0(analysis@id, "-", slugify(nm), ".png"),
      content = function(file) {
        grDevices::png(file, width = 1800, height = 1200, res = 200, bg = "white")
        on.exit(grDevices::dev.off(), add = TRUE)
        fn(res, popts())
      })
  })
  for (i in seq_along(res@tables)) local({
    i <- i; nm <- names(res@tables)[i]; tab <- res@tables[[i]]
    output[[paste0(prefix, "dl_table_", i)]] <- downloadHandler(
      filename = function() paste0(analysis@id, "-", slugify(nm), ".csv"),
      content = function(file) utils::write.csv(tab, file, row.names = FALSE))
  })
}

#' Results step UI for a run state (`idle`, `error` or `ok`).
#' @param st List with `status` plus `result` or `message`.
#' @param ns Module namespace function.
#' @noRd
wizard_results_ui <- function(st, ns) {
  if (st$status == "idle") {
    return(empty_state("chart", "Nothing to show yet", "Finish the previous steps to see results."))
  }
  if (st$status == "error") {
    return(tagList(
      div(class = "callout callout-error", role = "alert", studio_icon("alert", 18),
          div(strong("The analysis could not be run."), p(st$message))),
      tags$button(type = "button", class = "btn btn-secondary", `data-set-input` = ns("step_go"),
                  `data-value` = "1", studio_icon("left", 16), "Edit variables")))
  }
  div(class = "results",
    div(class = "results-head", h2("Results"),
        div(class = "results-actions",
            tags$button(type = "button", class = "btn btn-secondary", `data-set-input` = ns("step_go"),
                        `data-value` = "3", "Plot options"),
            tags$button(type = "button", class = "btn btn-primary", `data-set-input` = "studio_nav",
                        `data-value` = "project", "Back to analyses", studio_icon("right", 16)))),
    div(class = "callout callout-info", studio_icon("check", 18),
        p("Added to your project. Going back and running again updates the same item.")),
    result_body_ui(st$result, ns))
}

#' Tabset showing one `AnalysisResult`: summary, tables and plots.
#' @param res The `AnalysisResult`.
#' @param ns Namespace function of the module that registered the outputs.
#' @param prefix Same prefix given to `wizard_register_outputs()`.
#' @noRd
result_body_ui <- function(res, ns, prefix = "") {
  plot_names <- names(res@plots)
  tab_ids <- c("Summary", plot_names)
  div(class = "tabset",
    div(class = "tab-bar", role = "tablist",
        lapply(seq_along(tab_ids), function(i) {
          tags$button(type = "button", role = "tab", class = if (i == 1) "tab-btn is-active" else "tab-btn",
                      `data-tab` = i, tab_ids[i])
        })),
    div(class = "tab-panel is-active", `data-tab` = "1",
      div(class = "callout callout-info", studio_icon("info", 18), p(res@summary)),
      lapply(res@notes, function(n) div(class = "callout callout-warn", studio_icon("alert", 18), p(n))),
      if (length(res@methods)) tags$details(class = "methods-text",
        tags$summary("Methods text (to copy into your report)"),
        p(paste(res@methods, collapse = " "))),
      lapply(seq_along(res@tables), function(i) {
        studio_card(
          div(class = "table-head", h3(names(res@tables)[i]),
              downloadLink(ns(paste0(prefix, "dl_table_", i)), label = tagList(studio_icon("download", 14), "CSV"),
                           class = "btn-link")),
          results_table(res@tables[[i]]), class = "table-card")
      })),
    lapply(seq_along(plot_names), function(i) {
      div(class = "tab-panel", `data-tab` = i + 1L,
        div(class = "plot-card",
            div(class = "plot-head", h3(plot_names[i]),
                downloadLink(ns(paste0(prefix, "dl_plot_", i)), label = tagList(studio_icon("download", 14), "PNG"),
                             class = "btn-link")),
            plotOutput(ns(paste0(prefix, "plot_", i)), height = "460px")))
    }))
}
