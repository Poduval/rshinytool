---
paths:
  - "R/**/*.R"
  - "inst/**/*.R"
---
# R style (match existing code)

- 2-space indent, spaces not tabs (per `statstudio.Rproj`). UTF-8.
- Each file starts with a banner naming its layer and role, e.g. `# ==== Landing page: UI ====`.
- Internal functions and helpers are snake_case (`mod_hub_ui`, `plot_anova_box`); only exported launchers are camelCase (`statStudio`). Files and `inst/` dirs are kebab-case.
- Use `stop("...", call. = FALSE)` for user-facing errors.
- Package code in `R/` relies on `@import shiny` (see NAMESPACE); do not add `library()` calls in `R/`. `inst/stat-studio/app.R` only calls `statstudio:::studio_app()`.
- Internal helpers use `@noRd`; do not add exports without a roxygen block and a test.
- Do not add new dependencies without adding them to `DESCRIPTION` Imports and updating `renv.lock` (`renv::snapshot()`), and say so in the summary.
