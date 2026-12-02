# Getting started

**STATS Studio** is the Shiny app shipped by the statstudio package. You
install the package once, start the app from R, and then do everything
by pointing and dragging in your browser. There is no code to write, no
server and no account: the app runs on your own computer and your data
never leaves it.

## Install

``` r

# from GitHub
remotes::install_github("Poduval/statstudio")

# or from a release tarball
install.packages("statstudio_0.1.0.tar.gz", repos = NULL, type = "source")
```

The package needs R 4.1 or newer. Its only dependencies are `shiny`,
`S7` and `jsonlite`; every analysis uses base R.

## Launch

``` r

statstudio::app()
```

The app opens in your browser (or the RStudio / Positron viewer). Stop
it by pressing Esc or Ctrl+C in the R console, or by closing the R
session.

## 1. Load data

Start from the home page with **New project**: name it, then drop in
your own file, or try one of four built-in samples (`iris`, `mtcars`,
`ToothGrowth`, `PlantGrowth`) to explore the app first. The **Browse
example data** button on the home page (and the link on the New project
page) opens the **Data library**: 41 classic data sets that ship with R
(`datasets`, `MASS`, `survival`) with a description, size, missing
values and the methods each suits. Search, filter by field and press
**Start project**.

![The Data library lists example data sets and what each is good
for.](images/data-library.png)

The Data library lists example data sets and what each is good for.

![The home page: totals over all projects, the project table and the New
project button.](images/landing-light.png)

The home page: totals over all projects, the project table and the New
project button.

- **Files**: CSV, TSV, TXT, TAB and DAT, up to 50 MB. The delimiter is
  detected automatically (comma, semicolon, tab or pipe) and semicolon
  files are read with a decimal comma. Under **Import settings** you can
  override the delimiter and decimal mark, and say whether the first row
  holds column names.
- **Projects**: a saved `.ssproj` file reopens the whole workspace, data
  included. See [Projects, reports and
  scripts](https://poduval.github.io/statstudio/articles/projects-and-export.md).

The home page keeps all your projects: open one, or save and export it
from its row. The totals above the table show the number of projects,
the size of their data, the saved analyses by type, preparation steps
and chapters. Search by project or data name, or sort by date, name,
data size or number of analyses.

Everything has a dark theme as well. Use the moon button in the top bar;
the app remembers your choice.

![The same page in dark mode.](images/landing-dark.png)

The same page in dark mode.

## 2. Check how the data was read

Right after loading, the **Data** page shows what the app understood:
row and column counts, how many columns are numeric or categorical, the
number of missing cells, and a preview of the first rows.

![The data overview for iris.](images/overview-full.png)

The data overview for iris.

Each column gets a detected **type**, which decides where you can use it
later: numeric columns can be measured and modelled, categorical columns
define groups. If a guess is wrong, for example a numeric code such as
`cyl` that really is a group label, click **Treat as categorical** (or
**Treat as numeric**) on that row. The change applies everywhere in the
project.

The `mtcars` sample shows a mix of types, with the car names as a text
column:

![The data overview for mtcars, with several numeric columns and a
categorical one.](images/overview-mtcars.png)

The data overview for mtcars, with several numeric columns and a
categorical one.

## 3. Pick an analysis

From the project you choose **Add analysis**. The hub shows one card per
analysis; click a card to open its wizard.

![The analysis hub.](images/hub.png)

The analysis hub.

Every analysis follows the same four steps (Variables, Options, Plots,
Results), described in [Analyses in
detail](https://poduval.github.io/statstudio/articles/analyses.md).

## Who is it for?

- **People who do not code** get a guided route from a file to tables,
  plots and a plain-language conclusion.
- **People who know R** get a quick first look at new data. Every option
  mirrors the base R function it calls (`t.test`, `aov`, `lm`, `kmeans`,
  …), and **Export \> View R code** shows the whole session as a script
  you can copy and extend.

STATS Studio is meant for basic, routine analyses. It is not a
replacement for a full modelling workflow.
