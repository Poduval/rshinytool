# ==== Project data page, Explore tab: server ====
# Chooses the chart from the variable types and reuses the analyses' engines
# and plots, so nothing is computed here.

# One variable: histogram or bar chart of counts. Two: scatter plot, box plot
# or grouped bar chart. Returns `list(result, plot)`; errors are the engines'.
explore_chart <- function(data, x, y = NULL) {
  if (!length(y) || !nzchar(y) || identical(x, y)) y <- NULL
  numeric <- function(v) detect_type(data[[v]]) == "numeric"
  if (is.null(y) && numeric(x)) {
    if (all(is.na(data[[x]]))) stop("This variable has no values to plot.", call. = FALSE)
    res <- run_descriptives(data, list(vars = x), list(stats = "n"))   # only the plot is used
    return(list(result = res, plot = res@plots[["Histogram"]]))
  }
  roles <- list(x = x)
  type <- if (is.null(y)) {
    "bar"
  } else if (numeric(x) && numeric(y)) {
    roles$y <- y
    "scatter"
  } else if (numeric(x) || numeric(y)) {
    roles$y <- y
    "box"
  } else {
    roles$group <- y
    "bar"
  }
  res <- run_visualisation(data, roles, list(type = type, stat = "count"))
  list(result = res, plot = res@plots[[1L]])
}

mod_data_explore_server <- function(id, state) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns
    # keep the choice when the data changes, as long as the column still exists
    picker <- function(input_id, label, optional) {
      d <- state$data()
      labels <- vapply(names(d), function(nm) paste0(nm, "  \u00b7  ", detect_type(d[[nm]])), character(1))
      choices <- stats::setNames(names(d), labels)
      if (optional) choices <- c("(none)" = "", choices)
      now <- isolate(input[[input_id]])
      selectInput(ns(input_id), label, choices = choices, selectize = FALSE,
                  selected = if (length(now) && now %in% choices) now else choices[[1L]])
    }
    output$x_ui <- renderUI(picker("x", "Variable", FALSE))
    output$y_ui <- renderUI(picker("y", "Compare with (optional)", TRUE))

    chart <- reactive({
      d <- state$data()
      req(input$x %in% names(d))
      y <- input$y %||% ""
      tryCatch(explore_chart(d, input$x, if (y %in% names(d)) y), error = function(e) conditionMessage(e))
    })
    output$message <- renderUI({
      c <- chart()
      if (is.character(c)) return(div(class = "callout callout-warn", studio_icon("alert", 18), p(c)))
      lapply(c$result@notes, function(n) p(class = "muted", n))
    })
    output$plot <- renderPlot({
      c <- chart()
      req(is.list(c))
      c$plot(c$result, list())
    }, res = 96)
  })
}
