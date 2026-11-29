---
name: release-package
description: Bump the statstudio version, update NEWS and DESCRIPTION, build the source tarball into the gitignored release/, and check it. Use only when the user asks to release, bump the version, or build the package tarball.
disable-model-invocation: true
---

# Release statstudio

Follow `dev/build.R` order, but non-interactively and with confirmation at the irreversible steps.

1. Read `DESCRIPTION` and `NEWS.md`; propose the next version (patch bump unless analyses or exports were added or removed -> minor) and confirm with the user.
2. Update `DESCRIPTION` `Version` and `Date` (today). Add `# Changes in version X.Y.Z` with bullets on top of `NEWS.md`, summarising `git log` since the last version bump.
3. `Rscript -e 'devtools::document()'` and ensure `git status` shows no unexpected `man/`/`NAMESPACE` changes.
4. `Rscript -e 'devtools::check()'`. Stop and report on any ERROR or WARNING; do not build over a failing check.
5. `Rscript -e 'devtools::build(path = "release/", binary = FALSE, vignettes = TRUE)'` -> creates `release/statstudio_X.Y.Z.tar.gz`. Verify the file exists; attach it to a GitHub Release rather than committing it.
6. Show `git status` and a summary. Committing, tagging and pushing happen only if the user says so.

Do not run `devtools::install()` or edit `dev/build.R` as part of a release unless asked.
