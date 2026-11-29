# ==== Landing page: UI ====

mod_landing_ui <- function(id) {
  ns <- NS(id)
  samples <- sample_datasets()
  div(class = "page landing",
    div(class = "hero",
      span(class = "eyebrow", "Statistics without code"),
      h1("Analyse your data in minutes."),
      p(class = "lead", "Upload a file, pick an analysis, drag variables into place and read the results in plain language. Everything runs in R, on your machine.")
    ),
    uiOutput(ns("projects"), class = "projects-dash"),
    div(class = "landing-main",
      div(class = "landing-upload",
        div(class = "dropzone", id = ns("dropzone"), tabindex = "0", role = "button",
            `aria-label` = "Upload a data file: drop it here or press Enter to browse",
            studio_icon("upload", 38),
            h3("Drag & drop your data file"),
            p("CSV, TSV or TXT, up to 50 MB"),
            span(class = "btn btn-primary", "Browse files"),
            div(class = "dropzone-input",
                fileInput(ns("file"), NULL, multiple = FALSE, width = "100%",
                          accept = c(".csv", ".tsv", ".txt", ".tab", ".dat", "text/csv", "text/plain")))),
        tags$details(class = "import-settings",
          tags$summary("Import settings"),
          div(class = "settings-grid",
            selectInput(ns("sep"), "Delimiter", selectize = FALSE,
                        choices = c("Detect automatically" = "auto", "Comma" = "comma",
                                    "Semicolon" = "semicolon", "Tab" = "tab", "Pipe" = "pipe")),
            selectInput(ns("dec"), "Decimal mark", choices = c("Point (.)" = ".", "Comma (,)" = ","),
                        selectize = FALSE),
            checkboxInput(ns("header"), "First row contains column names", TRUE))),
        div(class = "samples",
          span(class = "samples-title", "No file at hand? Try a sample"),
          div(class = "samples-row",
            lapply(names(samples), function(nm) {
              actionButton(ns(paste0("sample_", nm)), class = "sample-btn",
                label = tagList(span(class = "sample-name", nm),
                                span(class = "sample-desc", samples[[nm]]$description)))
            }))),
        div(class = "open-project",
          span(class = "samples-title", "Or continue a saved project"),
          div(class = "dropzone dropzone-compact", tabindex = "0", role = "button",
              `aria-label` = "Open a saved project file",
              studio_icon("folder", 22),
              span("Open a project file (.ssproj)"),
              div(class = "dropzone-input",
                  fileInput(ns("project_file"), NULL, multiple = FALSE, accept = ".ssproj"))))
      ),
      div(class = "landing-caps",
        h2("What you can do"),
        div(class = "cap-grid",
          lapply(analysis_registry(), function(a) {
            div(class = "cap", div(class = "cap-icon", studio_icon(a@icon, 20)),
                div(h3(a@title), p(a@description)))
          })))
    )
  )
}
