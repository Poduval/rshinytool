# Methods text: helpers, and that every analysis describes the run it did.

s <- sample_datasets()
tg <- apply_types(s$ToothGrowth$data)
ir <- apply_types(s$iris$data)
tg_cat <- tg
tg_cat$dose <- factor(tg_cat$dose)
meth <- function(id, data, roles, opts = list()) {
  paste(get_analysis(id)@run(data, roles, opts)@methods, collapse = " ")
}

test_that("wording helpers", {
  expect_equal(methods_and(character()), "")
  expect_equal(methods_and("a"), "a")
  expect_equal(methods_and(c("a", "b")), "a and b")
  expect_equal(methods_and(c("a", "b", "c")), "a, b, and c")
  expect_equal(methods_alt("less"), "one-sided (less)")
  expect_equal(methods_alt("two.sided"), "two-sided")
  expect_equal(methods_plural("variable", 1L), "variable")
  expect_equal(methods_plural("variable", 2L), "variables")
  expect_match(methods_conf(0.95), "^95% confidence intervals$")
  expect_match(methods_alpha(0.05), "significance level was set at α = 0.05")
})

test_that("every registered analysis produces methods text", {
  cases <- list(
    descriptives = list(tg, list(vars = c("len", "supp"), group = "supp"), list(stats = "mean")),
    tests = list(tg, list(x = "len", y = "supp"), list(test = "t2")),
    anova = list(tg, list(response = "len", factors = "supp")),
    regression = list(tg, list(response = "len", predictors = "dose")),
    clustering = list(ir, list(vars = c("Sepal.Length", "Petal.Length")), list(k = 3)),
    visualisation = list(tg, list(x = "supp", y = "len"), list(type = "bar", stat = "mean"))
  )
  for (a in analysis_registry()) {
    case <- cases[[a@id]]
    res <- a@run(case[[1]], case[[2]], if (length(case) > 2L) case[[3]] else list())
    expect_gt(length(res@methods), 0L, label = a@id)
    expect_true(all(nzchar(res@methods)), info = a@id)
    expect_false(anyNA(res@methods), info = a@id)
  }
})

test_that("the methods describe the options that were actually used", {
  # tests: kind, alternative, confidence level, sample size
  m <- meth("tests", tg, list(x = "len", y = "supp"), list(test = "t2", var_equal = TRUE, conf = 0.9))
  expect_match(m, "Student's two-sample t-test")
  expect_match(m, "90% confidence intervals", fixed = TRUE)
  expect_match(m, "60 complete observations")
  m <- meth("tests", tg, list(x = "len", y = "supp"), list(test = "t2"))
  expect_match(m, "Welch's two-sample t-test")
  m <- meth("tests", tg, list(x = "len"), list(test = "t1", mu = 18, alternative = "greater"))
  expect_match(m, "one-sample t-test")
  expect_match(m, "hypothesised value 18")
  expect_match(m, "one-sided (greater)", fixed = TRUE)
  m <- meth("tests", tg, list(x = "len", y = "supp"), list(test = "wilcox"))
  expect_match(m, "Wilcoxon rank-sum")
  expect_match(m, "R's \"")
  expect_match(meth("tests", tg, list(x = "len"), list(test = "shapiro")), "Shapiro-Wilk")
  expect_match(meth("tests", tg_cat, list(x = "supp", y = "dose"), list(test = "chisq")), "chi-square test of independence")

  # anova: one-way, two-way with interaction, assumptions and post-hoc
  m <- meth("anova", tg, list(response = "len", factors = "supp"))
  expect_match(m, "one-way analysis of variance")
  expect_match(m, "Tukey")
  m <- meth("anova", tg_cat, list(response = "len", factors = "dose"),
            list(posthoc_method = "t", adjust = "bonferroni"))
  expect_match(m, "Bonferroni p-value adjustment")
  expect_no_match(m, "Tukey")

  ir <- apply_types(datasets::iris)
  m <- meth("tests", ir, list(x = names(ir)[1:2], y = "Species"), list(test = "kruskal", adjust = "BH"))
  expect_match(m, "run separately for each of 2 variables")
  expect_match(m, "Benjamini-Hochberg method, which controls the false discovery rate")
  m <- meth("tests", ir, list(x = "Sepal.Length", y = "Species"), list(test = "kruskal", adjust = "holm"))
  expect_match(m, "Kruskal-Wallis")
  expect_match(m, "Holm p-value adjustment")

  m <- meth("anova", tg_cat, list(response = "len", factors = c("supp", "dose")), list(interaction = TRUE))
  expect_match(m, "two-way analysis of variance")
  expect_match(m, "including their interaction")
  expect_match(m, "Type I")

  # regression and correlation
  m <- meth("regression", tg, list(response = "len", predictors = c("dose", "supp")))
  expect_match(m, "multiple linear regression")
  expect_match(m, "treatment contrasts")
  expect_match(m, "(reference: OJ)", fixed = TRUE)
  m <- meth("regression", tg, list(response = "len", predictors = "dose"))
  expect_match(m, "simple linear regression")
  expect_no_match(m, "treatment contrasts")
  m <- meth("regression", ir, list(predictors = c("Sepal.Length", "Petal.Length")), list(method = "spearman"))
  expect_match(m, "Spearman's rank correlation")
  expect_no_match(m, "Fisher")
  expect_match(meth("regression", ir, list(predictors = c("Sepal.Length", "Petal.Length"))), "Fisher's z")

  # clustering and descriptives
  m <- meth("clustering", ir, list(vars = c("Sepal.Length", "Petal.Length")), list(k = 3, nstart = 10, seed = 7))
  expect_match(m, "k = 3 clusters")
  expect_match(m, "best of 10 random starts")
  expect_match(m, "random seed 7")
  m <- meth("descriptives", tg, list(vars = c("len", "supp")), list(stats = c("mean", "sd")))
  expect_match(m, "the mean and the standard deviation")
  expect_match(m, "categorical variable supp was summarised by counts and percentages")
})

test_that("an analysis without methods still works and the wizard shows no block", {
  res <- AnalysisResult(summary = "x")
  expect_length(res@methods, 0L)
  expect_false(grepl("methods-text", paste(as.character(result_body_ui(res, shiny::NS("t"))), collapse = "")))
  res2 <- AnalysisResult(summary = "x", methods = c("One.", "Two."))
  html <- paste(as.character(result_body_ui(res2, shiny::NS("t"))), collapse = "")
  expect_match(html, "methods-text", fixed = TRUE)
  expect_match(html, "One. Two.", fixed = TRUE)
})
