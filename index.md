# statstudio

An R package that ships **STATS Studio**, a Shiny app for doing
statistics in R through a simple, drag-and-drop interface, with projects
to keep the work organised and an export of that work as R code.

**How it works:** install the package once, then launch the app from
inside R with
[`statstudio::app()`](https://poduval.github.io/statstudio/reference/app.md).
It opens a point-and-click interface in your browser, running locally on
your own computer. You do the analysis in the UI, with no coding, no
server and no account. Your data never leaves your machine.

## Table of contents

- [Why STATS Studio?](#why-stats-studio)
- [Installation](#installation)
- [Launching the app](#launching-the-app)
- [Tour](#tour)
- [Available analyses](#available-analyses)
- [Requirements](#requirements)
- [Documentation](#documentation)
- [Related tools](#related-tools)
- [How STATS Studio stands out](#how-stats-studio-stands-out)
- [Extending](#extending)
- [Contributors](#contributors)

## Why STATS Studio?

STATS Studio is R with a simple interface on top. You pick an analysis
and drag variables into slots, R does the computing, and your work is
kept as a project that you can take with you and continue in R.

![Workflow: bring data, prepare, analyse and organise it in STATS
Studio, then download the project folder and continue in
R](https://raw.githubusercontent.com/Poduval/statstudio/main/man/figures/workflow.svg)

Workflow: bring data, prepare, analyse and organise it in STATS Studio,
then download the project folder and continue in R

- 🖱️ **Work through a UI.** Upload a file, prepare the data and run
  analyses to get tables, plots and a plain-language conclusion, without
  writing code and without your data leaving your machine.
- 🗂️ **Manage the work as projects.** Chapters, row filters, notes,
  recorded preparation steps and a report keep a whole analysis
  together, saved automatically.
- 📦 **Continue in R.** Download the complete project folder: the R
  code, the prepared data and the report. Open the code, run it, change
  it and build on it.
- 🎓 **Start learning R coding.** The code comes from your own data and
  your own choices, so you can see how what you did on screen is written
  in R, for a simple project or a larger one with many chapters and
  preparation steps.
- ⚡ **Save time if you already know R.** Take a first look at new data,
  check assumptions and produce standard output, then carry on in your
  own scripts. The options map to the underlying R functions (`t.test`,
  `aov`, `lm`, `kmeans`, …).

## Installation

1.  Install [R](https://cran.r-project.org/) (4.1.0 or newer). An IDE
    such as RStudio or Positron is optional.
2.  Start R and install the package from GitHub (this also installs
    `shiny`, `S7`, `jsonlite` and `commonmark` from CRAN if missing):

``` r

install.packages("remotes")   # once, if you don't have it
remotes::install_github("Poduval/statstudio")
```

Alternatively, install from a release tarball downloaded from GitHub
Releases:

``` r

install.packages("statstudio_0.1.0.tar.gz", repos = NULL, type = "source")
```

Or from a local clone of the repository:

``` r

install.packages("devtools")  # once
devtools::install("path/to/statstudio")
```

## Launching the app

Start R (or RStudio / Positron), then run:

``` r

statstudio::app()
```

The app opens in your browser (or the RStudio viewer) and runs locally
on your computer. From there, everything is done in the UI: upload data,
pick an analysis, drag variables into slots and read the results. Stop
the app by interrupting the R console (Esc / Ctrl+C) or closing the R
session.

If the browser does not open automatically, copy the address printed in
the console (e.g. `http://127.0.0.1:1234`) into your browser.

## Tour

**1. Manage your projects.** The app opens on the **Home** page. Keep a
separate project for each study or data set: all of them are listed in
one table that you can search and sort, with their data, analyses and
when they were last saved, under totals across projects. Projects are
saved automatically on your computer. Press **Continue** to pick one up
where you left it. **Save** downloads a folder named after the project
with the full R code, the prepared data (`.RData`) and the report
(`.html` and `.qmd`); the **Export** menu has the single formats. A
`.ssproj` project file from another computer can be opened here too.

![Home page listing several projects, each with its data, analyses and
Continue, Save and Export
buttons](https://raw.githubusercontent.com/Poduval/statstudio/main/man/figures/01-landing.png)

Home page listing several projects, each with its data, analyses and
Continue, Save and Export buttons

**2. Start a project.** Click **New project**, name it, then drop in a
CSV/TSV/TXT file or try a built-in sample. Import settings cover
delimiter and decimal mark.

![New project: name it and add
data](https://raw.githubusercontent.com/Poduval/statstudio/main/man/figures/08-new-project.png)

New project: name it and add data

**3. Browse the Data library.** No data at hand? Open it from the top
bar. It lists the data of your saved projects and 41 classic example
data sets from R’s `datasets`, `MASS` and `survival` packages, each with
a description, size, share of missing values and the methods it suits.
Search, filter by field, open a data set to see its columns and first
rows, and press **Start project**.

![Data library: searchable example data
sets](https://raw.githubusercontent.com/Poduval/statstudio/main/man/figures/09-data-library.png)

Data library: searchable example data sets

**4. Check, prepare and explore.** The project’s own tabs are **Data**,
**Analyses** and **Report**. **Data** has three parts: **Overview**
(counts, detected types, missing values, preview; change a type if the
guess was wrong), **Prepare** (new columns, transforms, bins, merged
categories, filters) and **Explore** (quick charts of one or two
variables).

![Data overview with column types and
summaries](https://raw.githubusercontent.com/Poduval/statstudio/main/man/figures/02-data-overview.png)

Data overview with column types and summaries

**5. Set up an analysis.** Pick one from the **Analyses** tab and drag
variables into slots. Slots show which variable types they accept and
whether they are required. Click-to-assign works too.

![Wizard step 1: assigning variables to
roles](https://raw.githubusercontent.com/Poduval/statstudio/main/man/figures/04-wizard-variables.png)

Wizard step 1: assigning variables to roles

**6. Read the results.** Tables (downloadable as CSV), a plain-language
summary, and plots (downloadable as PNG), here the fit of a regression.

![Observed vs fitted plot of a
regression](https://raw.githubusercontent.com/Poduval/statstudio/main/man/figures/06-regression-plot.png)

Observed vs fitted plot of a regression

**7. Organise results in chapters.** Every result lands in a chapter of
your project. Each chapter has its own row filter, and items can be
reordered, edited or moved between chapters.

![Project view with a chapter, its row filter and a regression
result](https://raw.githubusercontent.com/Poduval/statstudio/main/man/figures/07-project.png)

Project view with a chapter, its row filter and a regression result

**8. Preview the report.** The **Report** tab shows the report before
you export it. Edit your title, introduction, headings and Markdown
notes there; everything R computed is locked. Export it as HTML, Quarto,
R Markdown or Markdown.

![Report preview with edit buttons on your own
text](https://raw.githubusercontent.com/Poduval/statstudio/main/man/figures/10-report-preview.png)

Report preview with edit buttons on your own text

## Available analyses

| Analysis | Based on |
|----|----|
| Descriptive statistics | `summary`, `sd`, `quantile`, `table` |
| Hypothesis tests | `t.test`, `wilcox.test`, `kruskal.test`, `var.test`, `shapiro.test`, `chisq.test`, `fisher.test`, `mcnemar.test`, `p.adjust` |
| ANOVA | `aov`, `TukeyHSD`, `pairwise.t.test`, `pairwise.wilcox.test`, `bartlett.test`, `kruskal.test` |
| Correlation & regression | `cor`, `cor.test`, `lm` |
| Clustering | `kmeans` |
| Visualisation | `plot`, `lines`, `barplot`, `pie`, `boxplot` |

## Requirements

| Requirement | Version / note |
|----|----|
| **R** | 4.1.0 or newer (developed on 4.5.0) |
| **[shiny](https://CRAN.R-project.org/package=shiny)** | web app framework |
| **[S7](https://CRAN.R-project.org/package=S7)** | 0.2.0 or newer, object system |
| **[jsonlite](https://CRAN.R-project.org/package=jsonlite)** | project files (`.ssproj`) |
| **[commonmark](https://CRAN.R-project.org/package=commonmark)** | 1.7 or newer, Markdown notes |
| Base R packages | `stats`, `graphics`, `grDevices`, `tools`, `utils` (ship with R) |
| A web browser | the interface runs in your browser, no internet connection needed |

All statistical analysis uses base R; there are no other R dependencies.
The interface is plain HTML/CSS/JavaScript bundled in the package, so it
works offline. `testthat` (\>= 3.0.0) is only needed to run the tests.

## Documentation

The full documentation, with a detailed screenshot of every step, is at
<https://poduval.github.io/statstudio/>:

- [Getting
  started](https://poduval.github.io/statstudio/articles/getting-started.html):
  install, launch, load and check data.
- [Analyses in
  detail](https://poduval.github.io/statstudio/articles/analyses.html):
  variables, options, tables and plots of every analysis.
- [Projects, reports and
  scripts](https://poduval.github.io/statstudio/articles/projects-and-export.html):
  chapters, row filters, and the HTML report, R script and data exports.
- [Reproducibility and
  methods](https://poduval.github.io/statstudio/articles/reproducibility.html):
  methods text, exported scripts and what runs where.

## Related tools

STATS Studio is not the only way to do statistics without code. Several
mature tools exist, and some cover far more methods. The summaries below
are based on each project’s own pages and an independent review, as read
in December 2026. Features change, so follow the links for the current
state.

### R packages

| Tool | What it can do | How it runs |
|----|----|----|
| [Radiant](https://radiant-rstats.github.io/docs/) ([CRAN](https://cran.r-project.org/package=radiant)) | Business analytics: data transformation and combining, visualisation, design of experiments and sampling, means and proportions, cross-tabs, correlation, linear and logistic regression, trees, random forest, neural networks, factor analysis, clustering, conjoint. Exports R code and R Markdown reports, and saves its state to a file | Shiny app in the browser, locally or on a server |
| [R Commander](https://cran.r-project.org/package=Rcmdr) | Long-standing menu-driven GUI for basic statistics, with a wide range of methods and many add-ons; saves R code and R Markdown ([review](https://r4stats.com/articles/software-reviews/r-gui-comparison/)) | Tcl/Tk desktop windows from R |
| [iNZight](https://inzight.nz/) and [iNZight Lite](https://github.com/iNZightVIT/Lite) | Picks suitable graphs, summaries and tests for the chosen variables, with regression and time series modules; the desktop version produces R scripts | Windows download, or the Shiny app Lite in the browser |
| [ezr](https://cran.r-project.org/package=ezr) | Basic statistical and graphical analyses of experimental data (last CRAN release: 2020) | Local Shiny app |
| [vvdoctor](https://cran.r-project.org/package=vvdoctor) | Statistical tests, with options that adapt to the selected columns | Local Shiny app |
| [GWalkR](https://github.com/Kanaries/GWalkR) | Tableau-style drag-and-drop charts for exploring a data frame; focused on visualisation, not statistical tests | Widget or Shiny app started from R |

### Desktop and other applications

| Tool | What it can do | How it runs |
|----|----|----|
| [jamovi](https://www.jamovi.org/features.html) | Imports CSV, Excel, SPSS, SAS, Stata and R data; descriptives, t-tests, ANOVA, regression, frequencies and factor analysis, plus a module library (e.g. mixed models, Bayesian methods); shows R code; keeps data and results in one file | Desktop app or jamovi Cloud |
| [JASP](https://jasp-stats.org/features/) | Frequentist and Bayesian analyses, including mixed models, factor analysis, SEM, meta-analysis, survival, time series and machine learning | Desktop app |
| [BlueSky Statistics](https://www.blueskystatistics.com/) | A very large menu of statistics, graphics, modelling, machine learning and quality control methods; exports to MS Office, R Markdown, HTML and LaTeX; free and paid editions | Desktop app (Windows, Mac) |
| [RKWard](https://rkward.kde.org/) | Dialogs for statistics and plots combined with a full R editor, data editor and package management | Desktop app (Windows, macOS, Linux) |

## How STATS Studio stands out

STATS Studio is about doing your analysis in R through a simple
interface, managing it as a project and taking it all with you as R
code. These are its design choices; some of the tools above share some
of them.

- **Simple interface.** One card per analysis, then a wizard with
  drag-and-drop slots that show which variable types they accept.
- **Project management.** A home page lists your projects. Inside each,
  results are kept in chapters with their own row filters, and can be
  edited, reordered or moved.
- **The complete project, in R.** **Save** downloads one folder (as a
  zip) with the R script, the prepared data (`.RData`) and the report
  (`.html` and `.qmd`). The script uses base R only and does not need
  statstudio, so you can continue working in R. Its plots are simplified
  versions of those in the app.
- **A way into R coding.** The script is laid out by chapter and
  analysis, with comments, and can be run one section at a time. It is a
  working starting point to learn from and to extend with more advanced
  methods.
- **Preparation is recorded.** New columns, transforms, bins, merged
  categories and filters are saved as project steps and written into the
  script.
- **Results in plain language.** Tables and plots come with a written
  summary, information pop-ups and an “About this method” text.
- **Report-ready.** Preview and edit a self-contained HTML report with
  your own notes, or export Markdown, R Markdown or Quarto with figures.
- **Small and local.** Four R package dependencies (`shiny`, `S7`,
  `jsonlite`, `commonmark`), analyses in base R, no account, and your
  data stays on your computer.

### When another tool may suit you better

STATS Studio currently reads delimited text files (CSV/TSV/TXT) and
offers the [analyses listed above](#available-analyses) in its
interface. It has no logistic regression, mixed models, Bayesian
methods, factor analysis or hierarchical clustering, and it is not yet
on CRAN. You can add such methods in R to the exported script; if you
want them in a point-and-click interface, look at jamovi, JASP, BlueSky
Statistics or Radiant.

## Extending

Analyses are plug-ins registered in `analysis_registry()`
(`R/studio-registry.R`). A new analysis is an engine (`R/calc-*.R`),
plots (`R/plot-*.R`) and an R script generator (`R/script-*.R`) and a
spec (`R/analysis-*.R`).

## Contributors

- Rakesh Poduval (author, maintainer)
