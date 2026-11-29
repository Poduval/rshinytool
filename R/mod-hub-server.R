# ==== Analysis hub: server ====

mod_hub_server <- function(id, state) {
  moduleServer(id, function(input, output, session) {
    output$subtitle <- renderText({
      ch <- project_get_chapter(state$project(), state$active())
      sprintf("The analysis will be added to chapter \"%s\" (%s).", ch@title,
              tolower(describe_filter(ch@filter)))
    })
  })
}
