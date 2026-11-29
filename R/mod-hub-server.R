# ==== Analysis hub: server ====

mod_hub_server <- function(id, state) {
  moduleServer(id, function(input, output, session) {
    output$subtitle <- renderText({
      d <- state$data()
      sprintf("Working with \"%s\": %d rows, %d columns.", state$rv$name, nrow(d), ncol(d))
    })
  })
}
