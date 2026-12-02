# Reproducibility and methods

A point-and-click tool is only useful for serious work if you can show
what was done. STATS Studio is built around that.

## Methods text for every analysis

Every result includes a **Methods text** block, written from what the
analysis actually ran: the test or model, the options, the sample size
and the significance level. For example, a two-sample test reports
whether Welch’s or Student’s variant was used, the alternative
hypothesis, the number of complete observations and the confidence
level. Copy it straight into a manuscript or report.

The HTML report collects all of them in a “Statistical methods” section,
together with a sentence naming the software and the R reference.

## An R script that matches the app

**Export \> View R code** (on a project’s row on the home page) shows
ordinary base-R code. Each analysis calls the same function the app does
(`t.test`, `aov`, `TukeyHSD`, `lm`, `kmeans`, …) with the options you
chose, so you can:

- re-run the analysis without the app, on any machine with R;
- read exactly what was done, which is a gentle way to learn R;
- extend the analysis with your own code.

The package’s own tests compare the script output with the app output
for every analysis, so the two cannot drift apart silently.

## What runs where

- The app runs **locally**. It needs no internet connection after the
  package is installed, and uploaded data is never sent anywhere.
- All statistics come from **base R** (`stats`, `graphics`,
  `grDevices`). The only R packages the app itself relies on are
  `shiny`, `S7`, `jsonlite` and `commonmark`.
- The interface is plain HTML, CSS and JavaScript bundled in the
  package.

## Data fingerprint and versions

The report appendix records a fingerprint of the data, the R version and
the package versions, so a reader can check that a report matches a data
set.

## Limits

STATS Studio is made for basic, routine analyses: describing data,
comparing groups, relating variables and finding clusters. It does not
cover mixed models, survival analysis, multiple imputation or other
advanced workflows. For those, start from the exported script, or use R
directly.
