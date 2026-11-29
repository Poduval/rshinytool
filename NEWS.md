# Changes in version 0.1.0

* Refactored launchers onto S7: `ShinyTool` base class, `HelloWorldTool` and
  `KmeansTool` subclasses, and a `run_app()` generic. `helloWorld()` and
  `kmeansClustering()` are unchanged for users.
* Now requires R >= 4.1.0 and the `S7` package; developed on R 4.5.0.
* Removed committed `release/` tarballs; `Packaging.R` moved to `dev/build.R`.
* Added `R-CMD-check` GitHub Actions workflow and S7 tests.

# Changes in version 0.0.2

* Updated package structure

# Changes in version 0.0.1

* Added 2 demo shiny dashboards 
