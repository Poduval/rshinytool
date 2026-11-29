---
name: check-package
description: Run the full verification pass for statstudio (document, tests, R CMD check) and report. Use before committing, after refactors or moving files in R/, or when asked to verify/validate the package.
---

# Check statstudio

Run from the repo root, non-interactively. Use `--vanilla` because the renv library may be empty.

1. `Rscript --vanilla -e 'devtools::document()'`, then `git status --short man NAMESPACE`. Unexpected diffs there mean a roxygen block changed; explain them.
2. `Rscript --vanilla -e 'devtools::test()'`. Report the `[ FAIL | WARN | SKIP | PASS ]` line. A `built under R version` warning is environmental, not a failure.
3. `Rscript --vanilla -e 'devtools::check()'` (add `args = "--no-manual"` if LaTeX is missing). Report every ERROR, WARNING and NOTE with its text.
4. Leftover scan: files in `R/` not matching a known prefix (`analysis-`, `calc-`, `core-`, `mod-`, `plot-`, `studio-`, `ui-`), empty directories under `inst/`, functions defined once and never called, stale names in `CLAUDE.md`/`.claude/` after renames.
5. Say plainly what failed or was skipped; never claim a pass you did not see.
