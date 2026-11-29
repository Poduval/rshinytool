# STATS Studio app classes

`StudioApp` is the S7 base class describing one bundled Shiny app. Each
app lives in `inst/<app_dir>/app.R`. Concrete tools are subclasses with
defaults filled in, and are launched with
[`run_app()`](https://poduval.github.io/statstudio/reference/run_app.md).

## Usage

``` r
StudioApp(title = character(0), app_dir = character(0))

StatStudioApp()
```

## Arguments

- title:

  Human readable title of the tool.

- app_dir:

  Name of the directory under `inst/` holding `app.R`.

## Value

An S7 object inheriting from `StudioApp`.

## Examples

``` r
StudioApp(title = "Demo", app_dir = "stat-studio")
#> <statstudio::StudioApp> Demo [inst/stat-studio]
StatStudioApp()
#> <statstudio::StatStudioApp> STATS Studio [inst/stat-studio]
```
