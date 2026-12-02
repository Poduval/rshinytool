# statstudio <img src="https://raw.githubusercontent.com/Poduval/statstudio/main/man/figures/logo.png" align="right" height="139" alt="statstudio hex sticker" />

A simple R package that ships **STATS Studio**, a no-code, drag-and-drop statistical analysis app built with Shiny.

**How it works:** install the package once, then launch the app from inside R with `statstudio::app()`. It opens a point-and-click interface in your browser, running locally on your own computer. You do the analysis in the UI, with no coding, no server and no account. Your data never leaves your machine.

## Why STATS Studio?

Most statistical questions are routine: *Do these groups differ? Are these two variables related? How are my observations clustered?* Answering them in R is easy if you know the functions, and a barrier if you don't. STATS Studio puts a guided interface on top of base R so that both audiences are served:

* **People who don't code** (students, analysts, lab and clinical teams, domain experts) can upload a file, drag variables into slots, and get tables, plots and a plain-language conclusion, with no code and no data leaving their machine.
* **People who know R** get a fast way to run a first look at new data, check assumptions, and produce standard output. Every option mirrors the underlying R function (`t.test`, `aov`, `lm`, `kmeans`, ...), so the results are exactly what you would get from the console, and are easy to reproduce or extend in your own scripts. It is also handy for handing a quick analysis tool to a colleague who does not use R.

STATS Studio is meant for **basic, routine analyses**. It is not a replacement for a full modelling workflow.

## Tour

**1. Start a project.** The **Home** page shows totals over your projects, lists them in a table you can search and sort, and explains the workflow; every export (report, R code, data, a project folder) is made from a project's row. Click **New project**, name it, then drop in a CSV/TSV/TXT file or try a built-in sample. Import settings cover delimiter and decimal mark.

No data at hand? Open the **Data library** from the top bar. It lists the data of your saved projects and 41 classic example data sets from R's `datasets`, `MASS` and `survival` packages, each with a description, size, share of missing values and the methods it suits. Search, filter by field, open a data set to see its columns and first rows, and press **Start project**.

![Data library: searchable example data sets](https://raw.githubusercontent.com/Poduval/statstudio/main/man/figures/09-data-library.png)

![New project: name it and add data](https://raw.githubusercontent.com/Poduval/statstudio/main/man/figures/08-new-project.png)

**2. Check, prepare and explore.** The project's own tabs are **Data**, **Analyses** and **Report**. **Data** has three parts: **Overview** (counts, detected types, missing values, preview; change a type if the guess was wrong), **Prepare** (new columns, transforms, bins, merged categories, filters) and **Explore** (quick charts of one or two variables).

![Data overview with column types and summaries](https://raw.githubusercontent.com/Poduval/statstudio/main/man/figures/02-data-overview.png)

**3. Pick an analysis.**

![Analysis hub with one card per analysis](https://raw.githubusercontent.com/Poduval/statstudio/main/man/figures/03-analysis-hub.png)

**4. Drag variables into slots.** Slots show which variable types they accept and whether they are required. Click-to-assign works too.

![Wizard step 1: assigning variables to roles](https://raw.githubusercontent.com/Poduval/statstudio/main/man/figures/04-wizard-variables.png)

**5. Read the results.** Tables (downloadable as CSV), a plain-language summary, and plots (downloadable as PNG), here a regression with coefficients, model fit and diagnostics.

![Regression results with coefficient table and summary](https://raw.githubusercontent.com/Poduval/statstudio/main/man/figures/05-regression-results.png)
![Observed vs fitted plot](https://raw.githubusercontent.com/Poduval/statstudio/main/man/figures/06-regression-plot.png)

**6. Organise it as a project.** Every result lands in a chapter of your project. Each chapter has its own row filter, and items can be reordered, edited or moved between chapters. Save the project to a `.ssproj` file, or export everything as one HTML report.

![Project view with a chapter, its row filter and a regression result](https://raw.githubusercontent.com/Poduval/statstudio/main/man/figures/07-project.png)

**7. Save and export from the home page.** Back on the project list, **Save** downloads a folder named after the project with the full R code, the prepared data (`.RData`) and the report (`.html` and `.qmd`); the **Export** menu has the single formats.

![Home page: totals and the table of your projects](https://raw.githubusercontent.com/Poduval/statstudio/main/man/figures/01-landing.png)

## Documentation

The full documentation, with a detailed screenshot of every step, is at <https://poduval.github.io/statstudio/>:

* [Getting started](https://poduval.github.io/statstudio/articles/getting-started.html): install, launch, load and check data.
* [Analyses in detail](https://poduval.github.io/statstudio/articles/analyses.html): variables, options, tables and plots of every analysis.
* [Projects, reports and scripts](https://poduval.github.io/statstudio/articles/projects-and-export.html): chapters, row filters, and the HTML report, R script and data exports.
* [Reproducibility and methods](https://poduval.github.io/statstudio/articles/reproducibility.html): methods text, exported scripts and what runs where.

## Available analyses

| Analysis | Based on |
|---|---|
| Descriptive statistics | `summary`, `sd`, `quantile`, `table` |
| Hypothesis tests | `t.test`, `wilcox.test`, `kruskal.test`, `var.test`, `shapiro.test`, `chisq.test`, `fisher.test`, `mcnemar.test`, `p.adjust` |
| ANOVA | `aov`, `TukeyHSD`, `pairwise.t.test`, `pairwise.wilcox.test`, `bartlett.test`, `kruskal.test` |
| Correlation & regression | `cor`, `cor.test`, `lm` |
| Clustering | `kmeans` |
| Visualisation | `plot`, `lines`, `barplot`, `pie`, `boxplot` |

## Requirements

| Requirement | Version / note |
|---|---|
| **R** | 4.1.0 or newer (developed on 4.5.0) |
| **[shiny](https://CRAN.R-project.org/package=shiny)** | web app framework |
| **[S7](https://CRAN.R-project.org/package=S7)** | 0.2.0 or newer, object system |
| **[jsonlite](https://CRAN.R-project.org/package=jsonlite)** | project files (`.ssproj`) |
| **[commonmark](https://CRAN.R-project.org/package=commonmark)** | 1.7 or newer, Markdown notes |
| Base R packages | `stats`, `graphics`, `grDevices`, `tools`, `utils` (ship with R) |
| A web browser | the interface runs in your browser, no internet connection needed |

All statistical analysis uses base R; there are no other R dependencies. The interface is plain HTML/CSS/JavaScript bundled in the package, so it works offline. `testthat` (>= 3.0.0) is only needed to run the tests.

## Installation

1. Install [R](https://cran.r-project.org/) (4.1.0 or newer). An IDE such as RStudio or Positron is optional.
2. Start R and install the package from GitHub (this also installs `shiny`, `S7`, `jsonlite` and `commonmark` from CRAN if missing):

```r
install.packages("remotes")   # once, if you don't have it
remotes::install_github("Poduval/statstudio")
```

Alternatively, install from a release tarball downloaded from GitHub Releases:

```r
install.packages("statstudio_0.1.0.tar.gz", repos = NULL, type = "source")
```

Or from a local clone of the repository:

```r
install.packages("devtools")  # once
devtools::install("path/to/statstudio")
```

## Launching the app

Start R (or RStudio / Positron), then run:

```r
statstudio::app()
```

The app opens in your browser (or the RStudio viewer) and runs locally on your computer. From there, everything is done in the UI: upload data, pick an analysis, drag variables into slots and read the results. Stop the app by interrupting the R console (Esc / Ctrl+C) or closing the R session.

If the browser does not open automatically, copy the address printed in the console (e.g. `http://127.0.0.1:1234`) into your browser.

## Extending

Analyses are plug-ins registered in `analysis_registry()` (`R/studio-registry.R`). A new analysis is an engine (`R/calc-*.R`), plots (`R/plot-*.R`) and an R script generator (`R/script-*.R`) and a spec (`R/analysis-*.R`).

## Contributors

* Rakesh Poduval (author, maintainer)