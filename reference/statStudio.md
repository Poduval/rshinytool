# STATS Studio

Interactive, no-code statistical workbench: upload a data set, inspect
it, then run descriptives, hypothesis tests, ANOVA, correlation and
regression, or k-means clustering with guided wizards.

## Usage

``` r
statStudio()
```

## Value

Nothing

## Details

Thin wrapper around `run_app(StatStudioApp())`.

## Examples

``` r
if (interactive()) {
  statStudio()
}
```
