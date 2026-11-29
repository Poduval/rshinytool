---
name: add-module
description: Add a new Shiny module (a page or view such as a new top-level screen) to STATS Studio with separate UI and server files. Use when the user wants a new screen/view/page that is not an analysis. For analyses use add-analysis.
---

# Add a Shiny module to STATS Studio

Modules are one UI file and one server file, wired into the shell. Read `R/mod-hub-ui.R`, `R/mod-hub-server.R` (smallest pair) first.

1. `R/mod-<name>-ui.R`: banner `# ==== <Title>: UI ====`, then `mod_<name>_ui <- function(id)` that starts with `ns <- NS(id)` and wraps everything in `div(class = "page <name>", ...)`. Every input/output id goes through `ns()`.
2. `R/mod-<name>-server.R`: banner `# ==== <Title>: server ====`, then `mod_<name>_server <- function(id, state)` using `moduleServer`. Shared data comes only via the `state` argument (`studio_state()`); no globals, no `<<-`. If a server grows past ~150 lines, move pure rendering into `mod-<name>-<part>.R` helpers (see `mod-wizard-results.R`).
3. Wire it in: add a `div(class = "view", data-view = "<name>", mod_<name>_ui("<name>"))` in `studio_ui()` (`R/studio-ui.R`), call `mod_<name>_server("<name>", state)` in `studio_server()` (`R/studio-server.R`), add `"<name>"` to `studio_views()` (`R/studio-state.R`), and a crumb/button using `data-set-input = "studio_nav"` if it needs navigation. Guard it in the router if it needs data.
4. Styles go in an existing file under `inst/stat-studio/www/css` (see `/add-frontend-asset` for new files).
5. Tests: extend `tests/testthat/test-studio-app.R` with a `shiny::testServer(mod_<name>_server, args = list(state = state), ...)` case and rely on its view-presence test.
6. `NEWS.md` bullet if user-visible. Then run `/check-package`.
