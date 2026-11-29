# Dev helper (not part of the package; see .Rbuildignore)
devtools::document()
devtools::test()
devtools::check()
# Build a tarball outside the repo; publish via GitHub Releases
devtools::build(path = tempdir())
