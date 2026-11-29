---
paths:
  - "DESCRIPTION"
  - "NAMESPACE"
  - "NEWS.md"
  - "man/**"
  - ".Rbuildignore"
  - "renv.lock"
  - "dev/**"
---
# Packaging and generated files

- `man/*.Rd` and `NAMESPACE` are roxygen2-generated (RoxygenNote 8.1.1). Edit roxygen comments in `R/`, then run `devtools::document()`. Never edit these by hand.
- Built tarballs are not committed (`release/` is gitignored); publish them via GitHub Releases.
- Version bumps touch `DESCRIPTION` (Version, and Date), and `NEWS.md` (new `# Changes in version X.Y.Z` section on top, bullet list).
- Files that must stay out of the built package are listed in `.Rbuildignore` (dev, .github, renv, renv.lock, .Rproj). Add new dev-only files there.
- The lockfile targets R 4.5.0; update it with `renv::snapshot()` after dependency changes.
- Committing, pushing, tagging or building a release are only done on explicit request.
