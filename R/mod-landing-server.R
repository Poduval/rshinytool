# ==== Landing page: server ====

mod_landing_server <- function(id, state) {
  moduleServer(id, function(input, output, session) {
    load_file <- function(go) {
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
      state$set_data(df, sub("\\.[^.]*$", "", f$name), go = go)
      studio_toast(session, sprintf("Loaded %s: %d rows, %d columns.", f$name, nrow(df), ncol(df)),
                   "success")
    }
    observeEvent(input$file, load_file(go = TRUE))
    observeEvent(list(input$sep, input$dec, input$header), {
      if (!is.null(input$file)) load_file(go = FALSE)
    }, ignoreInit = TRUE)

    observeEvent(input$project_file, {
      f <- input$project_file
      p <- withCallingHandlers(
        tryCatch(load_project(f$datapath), error = function(e) {
          studio_toast(session, conditionMessage(e), "error")
          NULL
        }),
        warning = function(w) {
          studio_toast(session, conditionMessage(w), "warn")
          invokeRestart("muffleWarning")
        })
      req(p)
      state$set_project(p, view = "project")
      studio_toast(session, sprintf("Opened project \"%s\".", p@name), "success")
    })

    samples <- sample_datasets()
    lapply(names(samples), function(nm) {
      observeEvent(input[[paste0("sample_", nm)]], {
        state$set_data(samples[[nm]]$data, nm)
        studio_toast(session, sprintf("Loaded sample data \"%s\".", nm), "success")
      })
    })
  })
}
