---
name: add-shiny-app
description: Add a new Shiny app to the rshinytool package (inst/ app, exported launcher, docs, NEWS, README). Use when the user asks to add, create or integrate a new Shiny tool/app/dashboard in this repo.
---

# Add a Shiny app to rshinytool

Inputs to settle first (ask only if unclear): app purpose, kebab-case name (e.g. `linear-regression`), camelCase launcher name (e.g. `linearRegression`), any new package dependencies.

1. **App**: create `inst/<kebab-name>/app.R` modelled on `inst/k-means-clustering/app.R` (`library(shiny)`, `# ==== Define UI ====`, `# ==== Define server ====`, `# ==== run app ====`, `shinyApp(ui, server)`). Follow `.claude/rules/shiny-apps.md`.
2. **Launcher**: add an S7 subclass of `ShinyTool` to `R/shiny-tool.R` (copy `HelloWorldTool`, set `title` and `app_dir`), then create `R/<kebab-name>.R` as a one-line wrapper `<launcher> <- function() run_app(<Class>())` with roxygen, copying `R/hello-world.R`.
3. **Dependencies**: if the app needs a package beyond shiny/base, add it to `DESCRIPTION` Imports (or Suggests if optional) and tell the user `renv::snapshot()` is needed. Do not run it unasked.
4. **Docs**: run `Rscript -e 'devtools::document()'` to regenerate `man/` and `NAMESPACE`. Confirm the new `export(...)` line appears.
5. **README**: add `` - `rshinytool:::<launcher>()` `` to the Application list (keep the existing `:::` style, with a source link if adapted from the Shiny gallery).
6. **NEWS**: add a bullet under a new top section for the next version (do not bump DESCRIPTION; that is `/release-package`).
7. **Verify**: Add `tests/testthat/test-<kebab-name>.R` (copy the pattern in `test-apps.R`). `Rscript -e 'devtools::load_all(); stopifnot(nzchar(system.file("<kebab-name>", package="rshinytool")))'` and `Rscript -e 'devtools::check()'`. Parse-check the app with `Rscript -e 'parse("inst/<kebab-name>/app.R")'`. If you can't run it interactively, say so.
8. Report the files changed. Do not commit unless asked.
