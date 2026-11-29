---
paths:
  - "inst/**"
  - "R/**/*.R"
---
# STATS Studio app (the only app in the package)

- One app: `inst/stat-studio/app.R` is a thin wrapper calling `statstudio:::studio_app()`. All app code is package code in `R/`, launched by `statStudio()` through `run_app(StatStudioApp())` (S7 only; no S3 constructors, S4 or R5).
- `R/` must stay flat (R CMD build ignores subfolders), so layers are filename prefixes: `studio-` (`-ui`, `-server`, `-app`, `-state`, `-contract`, `-registry`), `project-` (project model, filters, resolver, save/load; no Shiny), `core-` (data, validation, results helpers, methods-text helpers, plot theme), `ui-` (components, icons), `mod-<name>-ui.R` / `mod-<name>-server.R` per module (wizard also has `-results`), and per analysis `calc-` (pure engine), `plot-` (base graphics), `script-` (code generator for the R script export), `analysis-` (spec). Assets: `inst/stat-studio/www/{css,js}`.
- UI and server of a module live in separate files and are only coupled by the `id` and the arguments; a module's server never builds the UI for another module. Use `/add-module` for a new one.
- Extension point: an analysis is an `Analysis` S7 object listed in `analysis_registry()`. Adding one never touches hub, router, wizard or CSS. Use `/add-analysis`.
- Engines (`calc-*`) must not depend on Shiny; plots receive `(result, popts)`; the wizard calls `analysis@run(data, roles, opts)` and renders the `AnalysisResult`.
- Modules get shared state (`studio_state()`) passed explicitly; no globals, no `<<-`. Create module servers with `lapply`, not a `for` loop (lazy-evaluation capture bug).
- Pure Shiny on the R side: no bslib/shinyWidgets/DT/ggplot2. The front end is hand-written HTML/CSS/JS/SVG, bundled locally (no CDN, web fonts or icon libraries). No Bootstrap is loaded, so style Shiny inputs in `www/css`. JS custom message handlers must take one argument.
- Keep the app code-free for end users: sensible defaults, input validation via `validate_roles()`/`req()`, readable `stop(call. = FALSE)` messages from engines.
- Prefer built-in datasets or user uploads; never commit data with personal information.
- Reactive hygiene: derive data in `reactive()`, keep `render*` functions free of side effects, restore any changed global (`par()`, `palette()`, RNG via `with_seed()`) with `on.exit()`.
- Every exported launcher needs roxygen with `@title`, `@description`, `@return`, `@export`, and an `@examples` block guarded by `if (interactive())`.
