# Run a STATS Studio app

Generic that launches the Shiny app described by a
[StudioApp](https://poduval.github.io/statstudio/reference/StudioApp.md)
object.

## Usage

``` r
run_app(tool, ...)
```

## Arguments

- tool:

  A
  [StudioApp](https://poduval.github.io/statstudio/reference/StudioApp.md)
  object.

- ...:

  Passed on to methods.

## Value

Called for its side effect of running the app; returns `NULL` invisibly
when the app stops.

## Examples

``` r
if (interactive()) {
  run_app(StatStudioApp())
}
```
