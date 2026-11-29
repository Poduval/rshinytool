---
name: add-frontend-asset
description: Add or change a CSS or JS file of the STATS Studio front end (inst/stat-studio/www) and register it in the page. Use for new styles, client-side behaviour, custom message handlers or icons.
---

# Front-end assets

Assets are hand-written, bundled locally, no CDN, no Bootstrap, no npm build.

- **CSS** (`www/css/`): `tokens` (variables) -> `base` -> `layout` -> `components` -> `wizard` -> `results` -> `dark`. Put colours/spacing in `tokens.css` variables and override them in `dark.css`. New file: create it and add its stem to `.studio_css` in `R/studio-app.R`, in load order.
- **JS** (`www/js/`): plain scripts, no modules. `theme-init.js` runs in `<head>` to avoid flash; the rest are listed in `.studio_js` (`R/studio-app.R`). Custom message handlers take exactly one argument (`Shiny.addCustomMessageHandler("studio:x", function (msg) {...})`) and the R side sends them with `session$sendCustomMessage`.
- **Icons**: inline SVG paths in `.icon_paths` (`R/ui-icons.R`), used via `studio_icon(name, size)`. Add a path there; no icon fonts or image files.
- Keep accessibility: focus styles, `aria-*` on custom controls, keyboard operation for drag-and-drop alternatives (click variable then slot).
- `tests/testthat/test-studio-app.R` already checks that every listed CSS/JS file exists; add new names to the lists, not the test.
- Verify visually: `Rscript --vanilla -e 'devtools::load_all(); statStudio()'`, light and dark theme. If you cannot drive a browser, say so.
