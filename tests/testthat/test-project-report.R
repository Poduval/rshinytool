report_project <- function() {
  d <- datasets::ToothGrowth
  d$dose <- factor(d$dose)
  p <- Project(d, "Tooth <b>growth</b> study", "ToothGrowth")
  p <- project_add_chapter(p, "Vitamin C", Filter(list(FilterCondition("supp", "==", "VC"))))
  c1 <- p@chapters[[1]]@id
  p <- project_add_item(p, c1, Item("analysis", "descriptives",
    roles = list(vars = "len", group = "dose"), opts = list(stats = c("n", "mean"), digits = 2)))
  p <- project_add_item(p, c1, Item("note", text = "<script>alert(1)</script> check outliers"))
  p <- project_add_item(p, c1, Item("analysis", "tests", roles = list(x = "no_such_column", y = "dose")))  # cannot run
  p <- project_add_chapter(p, "All rows")
  c2 <- p@chapters[[2]]@id
  project_add_item(p, c2, Item("analysis", "tests",
    roles = list(x = "len", y = "supp"),
    opts = list(test = "t2", alternative = "two.sided", mu = 0, conf = 0.95, var_equal = FALSE)))
}

test_that("the report is a self-contained document that follows the project", {
  html <- build_report(report_project(), now = as.POSIXct("2026-01-02 03:04:00", tz = "UTC"))
  expect_match(html, "^<!doctype html>")
  expect_match(html, "<head><meta charset=\"utf-8\"", fixed = TRUE)
  expect_match(html, "<style>", fixed = TRUE)
  expect_match(html, "<title>Tooth &lt;b&gt;growth&lt;/b&gt; study</title>", fixed = TRUE)
  expect_match(html, "Tooth &lt;b&gt;growth&lt;/b&gt; study", fixed = TRUE)
  expect_match(html, "1. Vitamin C", fixed = TRUE)
  expect_match(html, "Subset: supp = VC (30 of 60 rows)", fixed = TRUE)
  expect_match(html, "All 60 rows", fixed = TRUE)
  expect_match(html, "Generated 2026-01-02 03:04", fixed = TRUE)
  expect_match(html, "Table 1.", fixed = TRUE)
  expect_match(html, "Figure 1.", fixed = TRUE)
  expect_match(html, "Methods and reproducibility", fixed = TRUE)
  expect_match(html, R.version.string, fixed = TRUE)
  expect_match(html, "Variables: len; Group by: dose", fixed = TRUE)
  # nothing is loaded from outside the file
  expect_no_match(html, "(src|href)=\"https?://")
})

test_that("user text is escaped and unusable items are reported, not hidden", {
  html <- build_report(report_project())
  expect_no_match(html, "<script>", fixed = TRUE)
  expect_match(html, "&lt;script&gt;alert(1)&lt;/script&gt; check outliers", fixed = TRUE)
  expect_match(html, "This item is not included", fixed = TRUE)
})

test_that("embedded plots are real PNG images", {
  html <- build_report(report_project())
  uri <- regmatches(html, regexpr("data:image/png;base64,[A-Za-z0-9+/=]+", html))
  expect_length(uri, 1L)
  bytes <- jsonlite::base64_dec(sub("^data:image/png;base64,", "", uri))
  expect_equal(as.integer(bytes[1:4]), c(0x89L, 0x50L, 0x4EL, 0x47L))
  expect_gt(length(unlist(gregexpr("data:image/png", html))), 3L)
})

test_that("figure and table numbers run through the whole report", {
  html <- build_report(report_project())
  n_tab <- length(gregexpr("<strong>Table [0-9]+\\.</strong>", html)[[1]])
  expect_gt(n_tab, 2L)
  expect_match(html, sprintf("Table %d.", n_tab), fixed = TRUE)
  expect_no_match(html, sprintf("Table %d.", n_tab + 1L), fixed = TRUE)
})

test_that("empty projects and unreadable filters still produce a report", {
  p <- Project(datasets::iris, "Empty")
  expect_match(build_report(p), "no chapters yet", fixed = TRUE)
  p <- project_add_chapter(p, "Broken", Filter(list(FilterCondition("zzz", "==", 1))))
  html <- build_report(p)
  expect_match(html, "filter could not be applied", fixed = TRUE)
  expect_match(html, "This chapter has no items", fixed = TRUE)
})

test_that("write_report writes UTF-8 and reuses the cache", {
  p <- report_project()
  cache <- new_result_cache()
  f <- tempfile(fileext = ".html")
  write_report(p, f, cache)
  expect_gt(file.size(f), 5000)
  expect_gt(length(ls(cache)), 0L)
  expect_match(paste(readLines(f, warn = FALSE, encoding = "UTF-8"), collapse = "\n"), "×", fixed = TRUE)
})

test_that("the report collects methods text per analysis, with subset, software and reference", {
  html <- build_report(report_project())
  expect_match(html, "<h3>Statistical methods</h3>", fixed = TRUE)
  expect_match(html, "Vitamin C, Descriptive statistics.", fixed = TRUE)
  expect_match(html, "This chapter used the subset supp = VC (30 of 60 rows).", fixed = TRUE)
  expect_match(html, "All rows, Hypothesis tests.", fixed = TRUE)
  expect_match(html, "Welch&#39;s two-sample t-test|Welch's two-sample t-test")
  expect_match(html, sprintf("R Core Team (%s). R: A language and environment", R.version$year), fixed = TRUE)
  expect_match(html, sprintf("R version %s.%s", R.version$major, R.version$minor), fixed = TRUE)
  # the failed item contributes no methods text
  expect_equal(length(gregexpr("<strong>[^<]*, Hypothesis tests\\.</strong>", html)[[1]]), 1L)
  # the second chapter has no filter, so no subset sentence follows its methods
  expect_no_match(html, "All rows, Hypothesis tests.</strong>[^<]*This chapter used", perl = TRUE)
})

test_that("the app shows the methods text next to the results", {
  p <- Project(datasets::ToothGrowth, "m")
  p <- project_add_chapter(p, "C")
  cid <- p@chapters[[1]]@id
  p <- project_add_item(p, cid, Item("analysis", "descriptives", roles = list(vars = "len"),
                                     opts = list(stats = "mean", digits = 2)))
  res <- resolve_item(p, cid, p@chapters[[1]]@items[[1]]@id)
  html <- as.character(result_body_ui(res$result, shiny::NS("x")))
  expect_match(html, "Methods text (to copy into your report)", fixed = TRUE)
  expect_match(html, "the mean was computed", fixed = TRUE)
})

test_that("markdown, Rmd and qmd exports are zips with the document and figures", {
  p <- report_project()
  for (fmt in c("md", "rmd", "qmd")) {
    zf <- tempfile(fileext = ".zip")
    write_markdown_zip(p, zf, fmt)
    ex <- tempfile(); dir.create(ex)
    utils::unzip(zf, exdir = ex)
    doc <- list.files(ex, pattern = paste0("\\.", md_formats[[fmt]], "$"))
    expect_length(doc, 1L)
    txt <- paste(readLines(file.path(ex, doc), warn = FALSE), collapse = "\n")
    expect_match(txt, "## 1. Vitamin C", fixed = TRUE)
    expect_match(txt, "**Table 1.**", fixed = TRUE)
    expect_match(txt, "![Figure 1.", fixed = TRUE)
    expect_match(txt, if (fmt == "md") "^# Tooth" else "^---\ntitle:")
    expect_true(file.exists(file.path(ex, "figures", "figure-01.png")))
  }
})
