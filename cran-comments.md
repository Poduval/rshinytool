## Submission

This is a new submission (statstudio 0.1.0).

## Files written to the user's system

While the app is in use, projects are autosaved to
`tools::R_user_dir("statstudio", "data")`. Users can delete saved projects from
the app's project list. `options(statstudio.workspace = "path")` changes the
folder and `options(statstudio.workspace = FALSE)` turns autosave off. The tests
set this option to a folder under `tempdir()`.

## Test environments

* local macOS, R 4.5.0 (`R CMD check --as-cran`, `_R_CHECK_FORCE_SUGGESTS_=true`)
* Ubuntu 24.04 (Docker, aarch64), R 4.6.2 (`--as-cran --no-manual`): OK

## R CMD check results

0 errors | 0 warnings | 2 notes

* "New submission" (CRAN incoming feasibility).
* "Skipping checking HTML validation: 'tidy' doesn't look like recent enough
  HTML Tidy": a local tool limitation, not a package issue.
