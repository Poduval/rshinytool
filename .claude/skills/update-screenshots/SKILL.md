---
name: update-screenshots
description: Regenerate the STATS Studio screenshots used in README.md (man/figures/*.png) after UI changes. Use when the user changed the UI/CSS/wizards, asks to refresh or update screenshots, or when README images look outdated.
---

# Update README screenshots

Screenshots are produced by driving the real app with headless Chrome (`puppeteer-core`). The script is `dev/screenshots/shoot.js` (dev-only, in `.Rbuildignore` via `dev`); images land in `man/figures/` (excluded from the built package).

## Steps

1. **Install once**: if `dev/screenshots/node_modules` is missing, run `npm install` in `dev/screenshots/`. Chrome must exist (macOS default path is auto-detected; otherwise pass `--chrome <path>` or set `CHROME_PATH`).
2. **Start the app in the background** from the repo root on a fixed port, using the working-tree code and an **empty scratch workspace** (otherwise the user's own projects appear in the images and sample projects are saved into their list):
   `Rscript --vanilla -e 'options(statstudio.workspace=tempfile("ws")); pkgload::load_all(".", quiet=TRUE); shiny::runApp(statstudio:::studio_app(), port=4321, launch.browser=FALSE)'`
   Wait until `curl -s localhost:4321` returns HTML.
3. **Shoot**: `node dev/screenshots/shoot.js` (options: `--port`, `--out`, `--chrome`). If it throws, the UI flow changed: fix the STEPS section (selectors such as `.chip-list .chip[data-var]`, `.role-slot[data-role]`, `.wiz-next`, `.tab-btn`, input `studio_nav`), re-run.
   For the article images (`vignettes/articles/images/`), restart the app (new empty workspace) and run `node dev/screenshots/shoot-docs.js`.
4. **Stop the app** (`pkill -f "port=4321"`).
5. **Look at every PNG** with the Read tool. Check for: toasts or spinners in frame, empty plots, cropped or wrong views, error messages. Re-shoot if anything is off.
6. **Keep README in sync**: image paths and captions in `README.md` must match the files. If a screen was added, removed or renamed, update both the script's STEPS and the README "Tour" section.
7. Report which images changed (`git status --short man/figures`). Do not commit unless asked.

## Notes

- **One picture per feature**, in the README and in the articles: no extra wizard steps, plot tabs or dark-mode copies. The README Tour and "Getting started" open with the home page listing several projects (managing several projects).
- Sample data (iris) keeps screenshots reproducible and free of private data; never screenshot user uploads.
- Viewport is 1400x900 at 2x. Keep it constant so images stay consistent across updates.
- Only static views are captured; the app is not modified.
