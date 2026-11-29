---
name: add-analysis
description: Add a new analysis card (descriptives, test, model, ...) to the Stat Studio app in statstudio. Use when the user asks to add, create or integrate a new analysis, statistical method, test or wizard.
---

# Add an analysis to Stat Studio

The package contains one app (`inst/stat-studio`). Analyses are plug-ins: the hub card, wizard, results view and tests are all generated from the registry, so a new analysis is three files plus one registry line. Read `R/analysis-descriptives.R`, `R/calc-descriptives.R` and `R/plot-descriptives.R` first; they are the template.

Settle first (ask only if unclear): purpose, kebab-case id (e.g. `logistic-regression`), the R functions it wraps, which variables it needs (role slots), which options mirror the R function arguments, and which plots. Use base R only (`stats`, `graphics`, `grDevices`, `utils`); no new dependencies without telling the user.

1. **Engine** `R/calc-<name>.R`: pure functions `data + roles + options -> list`. No Shiny, no plotting. Use helpers from `R/core-*.R` (`make_formula`, `tidy_htest`, `round_df`, `fmt_p`, `interpret_p`, `with_seed`, `opt_num/opt_flag/opt_chr`). Throw `stop("...", call. = FALSE)` with a user-readable message for bad input; the wizard shows it.
2. **Plots** `R/plot-<name>.R`: `function(result, popts)` drawing base graphics. Start with `local_studio_par()` and use `studio_palette()`; never change global `par()`/`palette()` without restoring. Read plot options from `popts` with `opt_num(popts, ...)` etc.
3. **Spec** `R/analysis-<name>.R`: `analysis_<name>()` returning `Analysis(id, title, description, icon, roles = list(RoleSpec(...)), options_ui = function(opt) ..., plot_options_ui = function(popt) ..., run = run_<name>)`. Inputs must use `opt("name")` / `popt("name")` for ids; values arrive as `opts$name` / `popts$name`. `run_<name>(data, roles, opts)` returns `AnalysisResult(tables, plots, notes, summary, payload, methods)`. `methods` is a character vector of sentences describing what was done (test or model used, key options, sample size, significance level), built from the fitted objects and options of the actual run (see `methods_*()` in the existing `analysis-*.R` files and `R/core-methods.R`); it feeds the copyable text in the results view and the report's methods section. Icon must exist in `.icon_paths` (`R/ui-icons.R`; add an SVG path there if needed).
4. **Register**: add `analysis_<name>()` to `analysis_registry()` in `R/studio-registry.R`. Nothing else (no hub, router or CSS edits).
5. **Tests**: `tests/testthat/test-calc.R` (engine vs the direct R call, error cases), add a case to `test-plots.R`, and a smoke case in `test-registry.R` (`cases` list). Run `Rscript --vanilla -e 'devtools::test()'`.
6. **Docs**: `NEWS.md` bullet under the top section; mention in `README.md` if it is user-visible. `man/` and `NAMESPACE` only change via `devtools::document()`.
7. **Verify** in the browser: `Rscript --vanilla -e 'devtools::load_all(); statStudio()'`; walk landing -> sample data -> the new card -> results. If you cannot drive a browser say so.
