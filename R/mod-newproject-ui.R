# ==== New project page: UI ====
# Step one of every project: name it and add its data.

mod_newproject_ui <- function(id) {
  ns <- NS(id)
  samples <- sample_datasets()
  div(class = "page new-project",
    div(class = "page-head",
      div(h1("New project"),
          p(class = "muted", "Name your project and add the data you want to analyse.")),
      div(class = "page-head-actions",
        tags$button(type = "button", class = "btn btn-secondary", `data-set-input` = "studio_nav",
                    `data-value` = "landing", "Back to projects"))),
    div(class = "landing-main",
      div(class = "landing-upload",
        textInput(ns("name"), "Project name", width = "100%",
                  placeholder = "e.g. Plant growth study (optional: the file name is used otherwise)"),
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
          tags$summary("Import settings (set these before choosing the file)"),
          div(class = "settings-grid",
            selectInput(ns("sep"), "Delimiter", selectize = FALSE,
                        choices = c("Detect automatically" = "auto", "Comma" = "comma",
                                    "Semicolon" = "semicolon", "Tab" = "tab", "Pipe" = "pipe")),
            selectInput(ns("dec"), "Decimal mark", choices = c("Point (.)" = ".", "Comma (,)" = ","),
                        selectize = FALSE),
            checkboxInput(ns("header"), "First row contains column names", TRUE)))),
      div(class = "landing-caps",
        div(class = "samples",
          span(class = "samples-title", "No file at hand? Start from a sample"),
          div(class = "samples-row",
            lapply(names(samples), function(nm) {
              actionButton(ns(paste0("sample_", nm)), class = "sample-btn",
                label = tagList(span(class = "sample-name", nm),
                                span(class = "sample-desc", samples[[nm]]$description)))
            })),
          tags$button(type = "button", class = "btn btn-secondary btn-sm library-link",
                      `data-set-input` = "studio_nav", `data-value` = "datasets",
                      sprintf("Browse all %d example data sets", nrow(dataset_library())))),
        p(class = "muted new-note",
          "Your data stays on this computer. The project is saved automatically and appears on the Projects page.")))
  )
}
