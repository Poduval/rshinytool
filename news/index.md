# Changelog

## statstudio 0.1.0

- **Data library.** New project now links to a **Data library** page
  that lists 41 small and medium-sized classic example data sets (up to
  1,000 rows) from the `datasets` package and the `MASS` and `survival`
  packages that ship with R, so nothing is downloaded. Each card shows
  the topic, a short description, rows, columns, numeric and categorical
  counts, the share of missing values and what the data set is good for
  (t-test, ANOVA, regression, clustering, …). Search by name or method,
  filter by field, and press **Start project** to begin. Data sets whose
  package is not installed are left out.
- **Projects first.** The landing page is now a home page: a short guide
  to how the app works, what it can do, and the list of your projects.
  Every project starts with **New project** (name it, then upload data
  or pick a sample), so the upload no longer sits on the home page. All
  exports now live on the project cards of that page (the Export and
  Save project buttons are gone from the top bar and the project page):
  **Save** downloads a folder named after the project with the full R
  code (`.R`), the prepared data (`.RData`) and the report (`.html` and
  `.qmd`); the **Export** menu has the single reports, R Markdown,
  Markdown, the R code, the data (CSV) and the `.ssproj` file.
- **More export formats.** Export now also offers **Quarto (.qmd)**, **R
  Markdown (.Rmd)** and **Markdown (.md)**: a zip with the document
  (same chapters, tables, conclusions and methods as the HTML report)
  and a `figures/` folder of PNGs. Results are static; use View R code
  for a recomputing script.
- **Reorder chapters.** In a project, drag chapters in the outline to
  reorder them (or use the up/down buttons). Numbers are automatic and
  shown in the outline, above the chapter title and in the exported
  report. Double-click a chapter in the outline to rename it.
- **New look.** The app, plots, HTML report and website now use a
  steel-blue, leaf-green and lime palette on deep navy (dark theme),
  with Plus Jakarta Sans headings bundled with the app (no web fonts are
  downloaded).
- **Projects dashboard.** The landing page (now “Projects” in the top
  bar) lists every project, so you can work on several at once: each
  card shows the dataset, chapters, analyses and when it was saved, with
  **Open**, **Report** (HTML) and delete. Projects are autosaved a
  moment after each edit into a workspace folder
  (`tools::R_user_dir("statstudio", "data")`; change it with
  `options(statstudio.workspace = "path")`, or `FALSE` to turn autosave
  off). The project you are working on is always shown in the top bar
  (click it to go to the project page), and the project page has an
  **Export report** button.
- New **Prepare your data** card on the Data page: add a calculated
  column (two columns, or a column and a number), transform a column
  (log, square root, z-score, rank, …), group a number into bins, merge
  categories, filter rows, or filter columns (keep only, or drop, the
  columns you choose). These steps run first, for every chapter, so
  chapters and analyses can narrow the rows further with their own
  filters. Steps are saved in the `.ssproj` file (project format version
  2; older files still open), listed in the report, and written as base
  R into **Export \> View R code**, so the whole preparation can be
  copied into a plain R session.
- **Multiple testing across a chapter.** When a chapter holds two or
  more p-values (hypothesis tests, ANOVA), the project page warns how
  many false positives to expect by chance and lists raw and adjusted
  p-values across the whole chapter (Holm by default; Bonferroni,
  Benjamini-Hochberg and others selectable). The HTML report adds the
  same table (Holm) to each such chapter. Analyses list their raw
  p-values in the new `AnalysisResult@pvalues`.
- **Multiple-testing support.** ANOVA post-hoc comparisons now offer
  Tukey HSD, pairwise t-tests (pooled SD) or pairwise Wilcoxon tests,
  with Holm, Bonferroni, Benjamini-Hochberg, Benjamini-Yekutieli,
  Hochberg or no p-value adjustment. The **Hypothesis tests** card gains
  Kruskal-Wallis (with adjusted pairwise Wilcoxon post-hoc), Fisher’s
  exact and McNemar tests, and accepts several first variables: the same
  test is run for each and raw and adjusted p-values are shown side by
  side. Methods text, plots, the info popups and the R code view follow.
- New **Visualisation** card in the hub: draw scatter, line, bar, pie
  and box plots of your data without running a test or model. Base
  graphics for now; options for the chart type, bar statistic, colour-by
  group, title, trend line and orientation. Included in the report and
  the R code view like every other analysis.
- New **pkgdown website** (<https://poduval.github.io/statstudio/>),
  published to GitHub Pages by the `pkgdown` workflow: getting started,
  an article per analysis with detailed screenshots, projects and
  exports, and reproducibility. `dev/screenshots/shoot-docs.js`
  regenerates the article images.
- The top bar no longer stacks the Export and Save project buttons.
- New app **STATS Studio**
  ([`statStudio()`](https://poduval.github.io/statstudio/reference/statStudio.md)):
  upload data or use samples, inspect it, then run descriptives,
  hypothesis tests, ANOVA, correlation and regression, or k-means
  clustering through guided wizards with drag-and-drop variable
  assignment, plots, plain-language conclusions and CSV/PNG downloads.
- Work is organised as a **project**: one dataset, with chapters that
  each have their own row filter (“males only”) and hold analyses and
  notes. Analyses are stored as specs and recomputed, so changing a
  chapter’s filter updates its results. Chapters can be duplicated to
  compare subsets. Projects are saved to and opened from a single
  `.ssproj` file (JSON, gzip-compressed). An item can be reopened with
  **Edit**: its variables and options are restored in the wizard, and
  re-running updates the same item.
- Items and chapters can be moved up and down, items can be moved to
  another chapter (they then use that chapter’s rows), and notes can be
  edited in place.
- Every analysis now writes a **methods text** from what it actually ran
  (test or model, options, sample size, significance level). It is shown
  as copyable text next to the results and collected in the report’s
  “Statistical methods” section, together with the software sentence and
  the R reference.
- **Export \> View R code** shows a plain base-R script (with a copy
  icon for the whole script) that reproduces the project: the data and
  column types, each chapter’s subset, and every analysis with its
  options and methods text as comments. It needs no packages beyond base
  R and its results are checked against the app’s. Small data sets are
  embedded; larger ones are read from **Export \> Data (CSV)**. Reports,
  scripts and data now live in one **Export** menu.
- **Export report** writes the project as one self-contained HTML file:
  chapters with their subset, each analysis’s conclusion, numbered
  tables and figures, your notes, and a methods and reproducibility
  appendix (data fingerprint, R and package versions, variables and
  options of every analysis). Items that cannot be computed are listed
  as such. It prints cleanly to PDF.
- The app code lives in the package (`R/studio-*.R`, `core-*`, `ui-*`,
  `mod-*`, `calc-*`, `plot-*`, `analysis-*`) and analyses are registered
  plug-ins; assets are in `inst/stat-studio/www`. Each module has
  separate `-ui.R` and `-server.R` files.
- **Breaking:** removed the demo apps and their exports `helloWorld()`,
  `kmeansClustering()`, `HelloWorldTool` and `KmeansTool`. k-means is
  now the Clustering analysis inside STATS Studio.
- **Breaking:** renamed the package from `rshinytool` to `statstudio`;
  the S7 classes `ShinyTool` and `StatStudioTool` are now `StudioApp`
  and `StatStudioApp`.
- `graphics`, `grDevices`, `stats` and `utils` (base R) are now listed
  in Imports.

## Changes in version 0.1.0

- Refactored launchers onto S7: `ShinyTool` base class, `HelloWorldTool`
  and `KmeansTool` subclasses, and a
  [`run_app()`](https://poduval.github.io/statstudio/reference/run_app.md)
  generic. `helloWorld()` and `kmeansClustering()` are unchanged for
  users.
- Now requires R \>= 4.1.0 and the `S7` package; developed on R 4.5.0.
- Removed committed `release/` tarballs; `Packaging.R` moved to
  `dev/build.R`.
- Added `R-CMD-check` GitHub Actions workflow and S7 tests.

## Changes in version 0.0.2

- Updated package structure

## Changes in version 0.0.1

- Added 2 demo shiny dashboards
