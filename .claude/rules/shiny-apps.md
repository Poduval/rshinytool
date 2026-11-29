---
paths:
  - "inst/**"
  - "R/**/*.R"
---
# Shiny apps and launchers

- Each app is a self-contained `inst/<kebab-name>/app.R` ending in `shinyApp(ui = ui, server = server)`. It must run on its own via `shiny::runApp("inst/<name>")` and via the launcher.
- Each app gets an S7 subclass of `ShinyTool` in `R/shiny-tool.R` whose `app_dir` matches the `inst/` directory name, plus a one-line launcher `fooBar <- function() run_app(FooBarTool())`. Use S7 only; no S3 constructors, S4 or R5 classes.
- Every launcher needs roxygen with `@title`, `@description`, `@return`, `@export`, and an `@examples` block guarded by `if (interactive())`.
- Keep apps code-free for end users (project goal): sensible defaults, input validation via `req()`/`validate()`, no required user code.
- Prefer built-in datasets or user uploads; never commit data with personal information.
- Reactive hygiene: derive data in `reactive()`, keep `render*` functions free of side effects, avoid global state mutation (restore any changed global such as `palette()` with `on.exit()`).
