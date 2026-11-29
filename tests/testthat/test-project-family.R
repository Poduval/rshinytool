# Multiple testing across a chapter: p-value collection, adjustment, warning, report.

family_project <- function(items) {
  p <- Project(apply_types(datasets::iris), "Family", "iris")
  p <- project_add_chapter(p, "Main", Filter())
  cid <- p@chapters[[1]]@id
  for (it in items) p <- project_add_item(p, cid, it)
  p
}

resolve_chapter <- function(p) {
  ch <- p@chapters[[1]]
  lapply(ch@items, function(it) list(item = it, res = resolve_item(p, ch@id, it@id)))
}

fam_items <- function() list(
  Item("analysis", "tests", roles = list(x = "Sepal.Length", y = "Species"), opts = list(test = "kruskal")),
  Item("analysis", "tests", roles = list(x = c("Sepal.Width", "Petal.Width"), y = "Species"),
       opts = list(test = "kruskal")),
  Item("note", text = "a note"),
  Item("analysis", "anova", roles = list(response = "Petal.Length", factors = "Species")),
  Item("analysis", "descriptives", roles = list(vars = "Sepal.Length"), opts = list(stats = "mean")))

test_that("analyses expose their raw p-values", {
  r <- run_tests(apply_types(datasets::iris), list(x = "Sepal.Length", y = "Species"), list(test = "kruskal"))
  expect_equal(unname(r@pvalues), stats::kruskal.test(Sepal.Length ~ Species, iris)$p.value)
  expect_match(names(r@pvalues), "Kruskal-Wallis.*Sepal.Length by Species")
  m <- run_tests(apply_types(datasets::iris), list(x = c("Sepal.Length", "Sepal.Width"), y = "Species"),
                 list(test = "kruskal"))
  expect_length(m@pvalues, 2L)
  expect_equal(unname(m@pvalues), unname(m@payload$res$pvals))   # raw, not adjusted
  a <- run_anova(apply_types(datasets::iris), list(response = "Sepal.Length", factors = "Species"), list())
  expect_length(a@pvalues, 1L)
  expect_length(run_descriptives(apply_types(datasets::iris), list(vars = "Sepal.Length"),
                                 list(stats = "mean"))@pvalues, 0L)
})

test_that("the chapter family collects p-values of ok analyses only", {
  fam <- chapter_family(resolve_chapter(family_project(fam_items())))
  expect_equal(nrow(fam), 4L)                       # 1 + 2 + 1; note and descriptives add none
  expect_equal(unique(fam$Item), c("1. Hypothesis tests", "2. Hypothesis tests", "4. ANOVA"))
  bad <- c(fam_items(), list(Item("analysis", "tests", roles = list(x = "nope", y = "Species"))))
  expect_equal(nrow(chapter_family(resolve_chapter(family_project(bad)))), 4L)   # incomplete item skipped
  expect_equal(nrow(chapter_family(list())), 0L)
})

test_that("family adjustment, warning and summary", {
  fam <- chapter_family(resolve_chapter(family_project(fam_items())))
  for (m in c("holm", "bonferroni", "BH")) {
    adj <- family_adjust(fam, m)
    expect_equal(adj[["p adj"]], stats::p.adjust(fam[["p raw"]], m), info = m)
  }
  expect_equal(family_adjust(fam, "bogus")[["p adj"]], stats::p.adjust(fam[["p raw"]], "holm"))
  w <- family_warning(fam)
  expect_match(w, "4 p-values from 3 analyses")
  expect_match(w, "19% chance", fixed = TRUE)       # 1 - 0.95^4
  expect_null(family_warning(fam[1, ]))
  expect_match(family_summary(family_adjust(fam, "holm"), "holm"), "4 of 4 tests are below 0.05")
  expect_match(family_display(family_adjust(fam, "holm"))[["p adj"]][1], "<0.0001|^0\\.")
})

test_that("the report adds a multiple-testing section only when a chapter has 2+ p-values", {
  html <- build_report(family_project(fam_items()))
  expect_match(html, "Multiple testing in this chapter", fixed = TRUE)
  expect_match(html, "Significant (adjusted)", fixed = TRUE)
  one <- build_report(family_project(fam_items()[c(1, 5)]))
  expect_no_match(one, "Multiple testing in this chapter", fixed = TRUE)
})

test_that("the project page shows the family card and reacts to the adjustment", {
  state <- studio_state()
  state$set_data(datasets::iris, "iris")
  cid <- shiny::isolate(state$rv$active)
  for (it in fam_items()) state$update(function(p) project_add_item(p, cid, it))
  shiny::testServer(mod_project_server, args = list(state = state), {
    session$setInputs(family_adjust = "bonferroni")
    html <- as.character(output$family_table$html)
    expect_match(html, "Bonferroni adjustment")
    expect_match(as.character(output$family$html), "Multiple testing in this chapter")
  })
})
