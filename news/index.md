# Changelog

## statstudio (development version)

- **Clearer navigation**: the top bar has **Home** and **Data library**;
  the open project has its own row of tabs: **Data**, **Analyses** and
  **Report**.
- **Data library**: also lists the data used in your saved projects, and
  every data set has a detail page with its columns, summaries and first
  rows.
- A project’s **Data** page has the tabs **Overview**, **Prepare** (with
  a preview of the result) and **Explore** (quick charts of one or two
  variables).
- The home page shows totals over all projects and lists them in a table
  you can search and sort.
- **Report preview**: see the report in the app before exporting it
  (Project \> Preview report). Your own text can be edited there:
  project title, introduction, closing remarks, chapter titles, headings
  and notes. Everything R computes (conclusions, tables, figures,
  methods text) is locked.
- Notes are Markdown, can be given a heading, and can be inserted
  anywhere in a chapter. The report can have an introduction and closing
  remarks. Raw HTML in a note is shown as text.
- The project file format is now version 3. Older files still open;
  version 3 files need this version of the package or later.
- New dependency: ‘commonmark’ (already required by ‘shiny’).
- Fixed: column names, data set names and other values could carry R
  code or raw HTML into the Markdown, R Markdown and Quarto exports.
- Fixed: a backslash in the project name broke the R Markdown and Quarto
  header.
- Fixed: a linked image in a note gave a link nested inside a link.

## statstudio 0.1.0

First release.

[`statstudio::app()`](https://poduval.github.io/statstudio/reference/app.md)
launches **STATS Studio**, a no-code, drag-and-drop statistical
workbench built with ‘shiny’. Everything runs locally in R.

### Help and notes

- The options step of every analysis has an “About this method” box for
  the method selected: what it does, what to check, how to read the
  result, and the help of the R functions used, read from the installed
  packages.
- You can write notes on any analysis result, on the results step or on
  the project page. They are printed with that analysis in the HTML
  report and the Markdown, R Markdown and Quarto exports, and as
  comments in the R script.

### Projects

- The landing page lists your projects and explains how the app works.
  Every project starts with **New project**: name it, then upload data
  or pick a sample from the **Data library**.
- The **Data library** lists 41 small and medium-sized classic data sets
  (up to 1,000 rows) from the `datasets`, `MASS` and `survival`
  packages, with a description, size, share of missing values and the
  methods each is good for. Nothing is downloaded; data sets whose
  package is not installed are left out.
- A project is one data set with **chapters**. Each chapter has its own
  row filter (“males only”) and holds analyses and notes. Analyses are
  stored as specs and recomputed, so changing a filter updates the
  results. Chapters can be duplicated, renamed, and reordered by drag
  and drop; items can be moved between chapters and edited again in
  their wizard.
- **Prepare your data** adds project-wide steps that run before chapter
  filters: calculated columns, transforms (log, square root, z-score,
  rank, …), bins, merged categories, row filters and column filters.
- Projects are autosaved to a workspace folder
  (`tools::R_user_dir("statstudio", "data")`; change it with
  `options(statstudio.workspace = "path")`, or `FALSE` to turn autosave
  off) and can be saved to and opened from a single `.ssproj` file.

### Analyses

- Descriptive statistics and a **Visualisation** card (scatter, line,
  bar, pie and box plots).
- Hypothesis tests (t, Wilcoxon, Kruskal-Wallis, chi-squared, Fisher’s
  exact, McNemar, …), ANOVA with post-hoc comparisons (Tukey HSD,
  pairwise t or Wilcoxon), correlation, regression, and k-means
  clustering.
- Multiple testing: adjustment methods (Holm, Bonferroni,
  Benjamini-Hochberg and others) for post-hoc comparisons and for
  several variables at once, plus a chapter-wide table of raw and
  adjusted p-values with a warning about expected false positives.
- Every analysis gives plots, a plain-language conclusion and a
  **methods text** written from what was actually run, with CSV and PNG
  downloads.

### Export and reproducibility

- **Report:** one self-contained HTML file with chapters, tables,
  figures, conclusions, notes and a methods and reproducibility
  appendix.
- **Quarto (.qmd), R Markdown (.Rmd) and Markdown (.md)** as a zip with
  a `figures/` folder.
- **View R code** shows a base-R script that reproduces the whole
  project (data, preparation steps, filters and every analysis); its
  results are checked against the app’s.
- **Save** downloads a project folder with the R code, prepared data and
  report.

### Website

- The pkgdown site <https://poduval.github.io/statstudio/> has a
  getting-started guide, one article per analysis, and articles on
  projects, exports and reproducibility.
