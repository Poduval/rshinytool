# ==== New project page: server ====
# Creates a project from an uploaded file or a sample data set, then moves on
# to the data overview.

mod_newproject_server <- function(id, state) {
  moduleServer(id, function(input, output, session) {
    start_project <- function(df, data_name) {
      state$set_data(df, data_name, name = input$name %||% "")
      updateTextInput(session, "name", value = "")
    }

    observeEvent(input$file, {
      f <- input$file
      req(f)
      df <- tryCatch(
        read_upload(f$datapath, sep = input$sep %||% "auto",
                    header = isTRUE(input$header), dec = input$dec %||% "."),
        error = function(e) {
          studio_toast(session, paste("Could not read the file:", conditionMessage(e)), "error")
          NULL
        })
      req(df)
      start_project(df, sub("\\.[^.]*$", "", f$name))
      studio_toast(session, sprintf("Loaded %s: %d rows, %d columns.", f$name, nrow(df), ncol(df)),
                   "success")
    })

    samples <- sample_datasets()
    lapply(names(samples), function(nm) {
      observeEvent(input[[paste0("sample_", nm)]], {
        start_project(samples[[nm]]$data, nm)
        studio_toast(session, sprintf("Loaded sample data \"%s\".", nm), "success")
      })
    })
  })
}
