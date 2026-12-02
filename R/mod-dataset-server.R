# ==== Data set detail page: server ====
# Shows `state$rv$dataset`: what the data is, its columns and first rows. A new
# project can be started from it.

# Everything the page needs about the chosen data set; `NULL` when it is gone.
dataset_detail <- function(source, id) {
  if (identical(source, "library")) {
    lib <- dataset_library()
    row <- lib[lib$id == id, , drop = FALSE]
    df <- load_library_dataset(id)
    if (!nrow(row) || is.null(df)) return(NULL)
    return(list(source = source, title = row$title, name = id, raw = df, data = apply_types(df),
                about = row$about, good_for = row$good_for, package = row$package, field = row$field))
  }
  p <- tryCatch(suppressWarnings(workspace_load(id)), error = function(e) NULL)
  if (is.null(p)) return(NULL)
  all <- workspace_datasets(workspace_list())
  used <- all[all$data_hash == p@data_hash, , drop = FALSE]
  list(source = "project", title = p@data_name, name = p@data_name, raw = p@data,
       data = apply_types(p@data, p@overrides),
       project_ids = if (nrow(used)) used$project_ids[[1L]] else id,
       project_names = if (nrow(used)) used$project_names[[1L]] else p@name)
}

mod_dataset_server <- function(id, state) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns
    detail <- reactive({
      sel <- state$rv$dataset
      req(sel)
      if (sel$source == "project") state$rv$workspace
      dataset_detail(sel$source, sel$id)
    })

    output$body <- renderUI({
      d <- detail()
      if (is.null(d)) return(div(class = "empty-note", p("This data set is no longer available.")))
      dataset_page(d, ns)
    })

    observeEvent(input$start, {
      d <- detail()
      req(d)
      state$set_data(d$raw, d$name, name = d$title)
      studio_toast(session, sprintf("Started a project with \"%s\".", d$name), "success")
    })
    observeEvent(input$open_project, open_workspace_project(session, state, input$open_project))
  })
}

dataset_page <- function(d, ns) {
  library <- d$source == "library"
  doc <- if (library) r_doc_text(d$name, d$package)
  tagList(
    div(class = "page-head",
      div(h1(d$title),
          p(class = "muted",
            if (library) sprintf("%s \u00b7 %s from the {%s} package", d$field, d$name, d$package)
            else "Data used in your saved projects, as imported.")),
      actionButton(ns("start"), "Start project with this data", class = "btn btn-primary")),
    if (library) studio_card(p(d$about), p(class = "lib-good", tags$strong("Good for: "), d$good_for),
      if (!is.null(doc)) tags$details(class = "method-doc",
        tags$summary("R documentation for this data set"), tags$pre(doc))),
    if (!library) studio_card(title = "Used in",
      tags$ul(class = "used-in", lapply(seq_along(d$project_ids), function(i) {
        tags$li(span(d$project_names[[i]]),
                tags$button(type = "button", class = "btn btn-secondary btn-sm", `data-set-input` = ns("open_project"),
                            `data-value` = d$project_ids[[i]], "Open"))
      }))),
    div(class = "kpi-row", data_kpis(d$data)),
    studio_card(title = "Columns", subtitle = "Type, missing values and a quick look at each variable.",
                profile_table(profile_data(d$data))),
    studio_card(title = "Preview", subtitle = "First 20 rows.",
                results_table(utils::head(d$data, 20L), max_rows = 20L)))
}
