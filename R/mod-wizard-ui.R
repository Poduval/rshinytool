# ==== Generic wizard: UI ====
# Drives every analysis from its `Analysis` spec: variables -> options ->
# plot options -> results. Analyses never touch these files.

.wizard_steps <- c("Variables", "Options", "Plots", "Results")

mod_wizard_ui <- function(id, analysis) {
  ns <- NS(id)
  opt <- function(name) ns(paste0("opt_", name))
  popt <- function(name) ns(paste0("popt_", name))
  div(class = "wizard", id = ns("root"), `data-roles-input` = ns("roles"), `data-step` = "1",
    div(class = "wiz-head",
      tags$button(type = "button", class = "btn-link back-link", `data-set-input` = "studio_nav",
                  `data-value` = "hub", studio_icon("left", 16), "All analyses"),
      div(class = "wiz-title", div(class = "analysis-icon small", studio_icon(analysis@icon, 20)),
          div(h1(analysis@title, analysis_info_button(analysis, ns("info"))),
              p(class = "muted", analysis@description))),
      stepper_ui(ns("step_go"), .wizard_steps),
      analysis_info_dialog(analysis, ns("info"))),
    div(class = "wiz-body",
      tags$aside(class = "data-pane",
        div(class = "pane-head", h2("Variables"),
            div(class = "search", studio_icon("search", 16),
                tags$input(type = "search", class = "var-search", placeholder = "Search",
                           `aria-label` = "Search variables"))),
        uiOutput(ns("vars"), class = "chip-list")),
      tags$main(class = "canvas",
        tags$section(class = "step-panel is-active", `data-step` = "1",
          h2("Assign your variables"),
          p(class = "muted", "Drag variables from the left into the slots, or click a variable and then a slot."),
          div(class = "slots", lapply(analysis@roles, role_slot)),
          uiOutput(ns("issues"))),
        tags$section(class = "step-panel", `data-step` = "2",
          h2("Options"), p(class = "muted", "Defaults are sensible. Change only what you need."),
          studio_card(analysis@options_ui(opt)),
          uiOutput(ns("method_help"))),
        tags$section(class = "step-panel", `data-step` = "3",
          h2("Plot options"), p(class = "muted", "Adjust how plots look. They can be changed after running too."),
          studio_card(analysis@plot_options_ui(popt))),
        tags$section(class = "step-panel", `data-step` = "4",
          uiOutput(ns("results")),
          # static, so typing is not interrupted when results redraw; shown
          # only once there are results (wizard.css)
          studio_card(class = "comment-card",
            textAreaInput(ns("comment"), "Your notes on these results", rows = 5, width = "100%",
                          placeholder = "Interpretation, context or conclusions"),
            p(class = "muted", "Saved automatically and printed with this analysis in the exported report."))))),
    div(class = "wiz-foot",
      tags$button(type = "button", class = "btn btn-secondary wiz-back", `data-set-input` = ns("step_go"),
                  `data-value` = "back", studio_icon("left", 16), "Back"),
      tags$button(type = "button", class = "btn btn-primary wiz-next", `data-set-input` = ns("step_go"),
                  `data-value` = "next", span(class = "wiz-next-label", "Next"), studio_icon("right", 16))))
}
