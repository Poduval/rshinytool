---
paths:
  - "R/**/*.R"
  - "inst/**/*.R"
  - "Packaging.R"
---
# R style (match existing code)

- 2-space indent, spaces not tabs (per `rshinytool.Rproj`). UTF-8.
- Section banners as in existing apps: `# ==== Define UI ====`, `# ==== Define server ====`, `# ==== run app ====`.
- Functions are camelCase; files and `inst/` dirs are kebab-case.
- Use `stop("...", call. = FALSE)` for user-facing errors.
- Package code in `R/` relies on `@import shiny` (see NAMESPACE); do not add `library()` calls in `R/`. Standalone `inst/*/app.R` files use `library(shiny)` because they run outside the package namespace.
- Do not add new dependencies without adding them to `DESCRIPTION` Imports and updating `renv.lock` (`renv::snapshot()`), and say so in the summary.
