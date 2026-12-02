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
`S7`, `jsonlite` and `commonmark`; every analysis uses base R.

## Launch

``` r

statstudio::app()
```

The app opens in your browser (or the RStudio / Positron viewer). Stop
it by pressing Esc or Ctrl+C in the R console, or by closing the R
session.

## 1. Manage your projects

The app opens on the **Home** page. Keep a separate project for each
study or data set: all of them are listed in one table, with their data,
analyses and when they were last saved. Projects are saved automatically
on your computer.

![The home page with several projects: totals, the project table and the
buttons on each row.](images/landing-light.png)

The home page with several projects: totals, the project table and the
buttons on each row.

- **Switch between projects**: press **Open** on a row, or **Continue**
  on the project you are working on.
- **Find one**: search by project or data name, or sort by date, name,
  data size or number of analyses.
- **See the whole picture**: the totals above the table show the number
  of projects, the size of their data, the saved analyses by type,
  preparation steps and chapters.
- **Take it with you**: save or export a project from its row, or open a
  `.ssproj` file from another computer.
- **Tidy up**: the bin button removes a project you no longer need.

## 2. Load data

Start from the home page with **New project**: name it, then drop in
your own file, or try one of four built-in samples (`iris`, `mtcars`,
`ToothGrowth`, `PlantGrowth`) to explore the app first. **Data library**
in the top bar (also behind **Browse example data** on the home page)
lists the data of your saved projects and 41 classic data sets that ship
with R (`datasets`, `MASS`, `survival`) with a description, size,
missing values and the methods each suits. Search, filter by field,
choose **View details** to see a data set’s columns and first rows, and
press **Start project**.

![New project: name it, then add a file or pick a
sample.](images/new-project.png)

New project: name it, then add a file or pick a sample.

![The Data library lists example data sets and what each is good
for.](images/data-library.png)

The Data library lists example data sets and what each is good for.

- **Files**: CSV, TSV, TXT, TAB and DAT, up to 50 MB. The delimiter is
  detected automatically (comma, semicolon, tab or pipe) and semicolon
  files are read with a decimal comma. Under **Import settings** you can
  override the delimiter and decimal mark, and say whether the first row
  holds column names.
- **Saved projects**: a `.ssproj` file reopens a whole project, data
  included. See [Projects, reports and
  scripts](https://poduval.github.io/statstudio/articles/projects-and-export.md).

Everything has a dark theme as well. Use the moon button in the top bar;
the app remembers your choice.

## 3. Check how the data was read

A project has its own tabs below the top bar: **Data**, **Analyses** and
**Report**. Right after loading, **Data \> Overview** shows what the app
understood: row and column counts, how many columns are numeric or
categorical, the number of missing cells, and a preview of the first
rows.

![The data overview for iris.](images/overview-full.png)

The data overview for iris.

Each column gets a detected **type**, which decides where you can use it
later: numeric columns can be measured and modelled, categorical columns
define groups. If a guess is wrong, for example a numeric code such as
`cyl` that really is a group label, click **Treat as categorical** (or
**Treat as numeric**) on that row. The change applies everywhere in the
project.

**Data \> Prepare** adds calculated columns, transforms, bins, merged
categories and filters, and shows the result underneath. The steps run
before every analysis, are saved with the project and appear in the R
code.

![Prepare: a calculated column, with the result
underneath.](images/data-prepare.png)

Prepare: a calculated column, with the result underneath.

**Data \> Explore** draws a quick chart of one or two variables: a
histogram or bar chart for one, and a scatter plot, box plot or grouped
bar chart for two. Explore saves nothing; use the Visualisation analysis
for a chart you want to keep.

![Explore: a quick scatter plot of two numeric
variables.](images/data-explore.png)

Explore: a quick scatter plot of two numeric variables.

## 4. Pick an analysis

From the project you choose **Add analysis**. The hub shows one card per
analysis; click a card to open its wizard.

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
