s <- sample_datasets()
tg <- apply_types(s$ToothGrowth$data)
ir <- apply_types(s$iris$data)
mt <- apply_types(s$mtcars$data)
mt$gear <- factor(mt$gear)

test_that("descriptives match base R", {
  r <- calc_descriptives(ir, c("Sepal.Length", "Species"), stats = c("n", "mean", "sd"), digits = 6)
  expect_equal(r$numeric$Mean, mean(ir$Sepal.Length), tolerance = 1e-5)
  expect_equal(r$numeric$`Std. dev.`, stats::sd(ir$Sepal.Length), tolerance = 1e-5)
  expect_equal(r$freq$Species$Count, c(50L, 50L, 50L))
  g <- calc_descriptives(ir, "Sepal.Length", group = "Species", stats = "mean", digits = 6)
  expect_equal(g$numeric$Mean, as.vector(tapply(ir$Sepal.Length, ir$Species, mean)), tolerance = 1e-5)
  expect_error(calc_descriptives(ir, "Sepal.Length", stats = character()), "statistic")
})

test_that("tests match the underlying R functions", {
  r <- calc_test(tg, "len", "supp", "t2")
  expect_equal(r$test$p.value, stats::t.test(len ~ supp, tg)$p.value)
  expect_equal(calc_test(ir, "Sepal.Length", test = "t1", mu = 5)$test$statistic,
               stats::t.test(ir$Sepal.Length, mu = 5)$statistic)
  expect_equal(calc_test(ir, "Sepal.Length", "Sepal.Width", "tpair")$test$p.value,
               stats::t.test(ir$Sepal.Length, ir$Sepal.Width, paired = TRUE)$p.value)
  expect_equal(calc_test(mt, "cyl", "gear", "chisq")$test$p.value,
               suppressWarnings(stats::chisq.test(table(mt$cyl, mt$gear))$p.value))
  expect_equal(calc_test(tg, "len", "supp", "var")$test$p.value, stats::var.test(len ~ supp, tg)$p.value)
  expect_error(calc_test(ir, "Species", test = "t1"), "numeric")
  expect_error(calc_test(ir, "Sepal.Length", "Species", "t2"), "exactly 2 groups")
  expect_error(calc_test(ir, "Sepal.Length", test = "chisq"), "second variable")
})

test_that("new tests match the underlying R functions", {
  expect_equal(calc_test(ir, "Sepal.Length", "Species", "kruskal")$test$p.value,
               stats::kruskal.test(Sepal.Length ~ Species, ir)$p.value)
  expect_error(calc_test(ir, "Sepal.Length", test = "kruskal"), "grouping")
  tab <- table(mt$am, mt$vs)
  mt$am <- factor(mt$am); mt$vs <- factor(mt$vs)
  expect_equal(calc_test(mt, "am", "vs", "fisher")$test$p.value, stats::fisher.test(tab)$p.value)
  expect_equal(calc_test(mt, "am", "vs", "mcnemar")$test$p.value, stats::mcnemar.test(tab)$p.value)
  expect_error(calc_test(mt, "am", test = "fisher"), "second variable")
})

test_that("Kruskal-Wallis post-hoc pairs use the chosen adjustment", {
  r <- calc_test(ir, "Sepal.Length", "Species", "kruskal", adjust = "bonferroni")
  ref <- stats::pairwise.wilcox.test(ir$Sepal.Length, ir$Species, p.adjust.method = "bonferroni")$p.value
  expect_equal(r$pairwise$`p adj`, ref[!is.na(ref)])
  expect_null(calc_test(tg, "len", "supp", "kruskal")$pairwise)   # 2 groups: no post-hoc
})

test_that("several variables get adjusted p-values", {
  xs <- names(ir)[1:4]
  for (m in c("holm", "bonferroni", "BH", "none")) {
    r <- calc_test_multi(ir, xs, "Species", "kruskal", adjust = m)
    raw <- vapply(xs, function(v) stats::kruskal.test(ir[[v]] ~ ir$Species)$p.value, numeric(1))
    expect_equal(r$pvals, raw, info = m)
    expect_equal(r$adjusted, stats::p.adjust(raw, m), info = m)
  }
  r <- calc_test_multi(ir, c("Sepal.Length", "Species"), "Species", "kruskal")   # one variable cannot run
  expect_equal(r$x, "Sepal.Length")
  expect_equal(names(r$failed), "Species")
  expect_error(calc_test_multi(ir, c("Species", "Species"), "Species", "kruskal"), "numeric")
  expect_error(calc_test_multi(ir, xs[1:2], xs[3], "tpair"), "single first variable")
  res <- run_tests(ir, list(x = xs, y = "Species"), list(test = "kruskal", adjust = "holm"))
  expect_match(res@summary, "4 of 4 tests are significant")
  expect_equal(names(res@tables)[1], "Adjusted p-values")
})

test_that("pairwise_table matches pairwise.t.test and pairwise.wilcox.test", {
  g <- ir$Species; y <- ir$Sepal.Width
  for (a in c("holm", "bonferroni", "BH")) {
    t1 <- pairwise_table(y, g, "t", a)
    ref <- stats::pairwise.t.test(y, g, p.adjust.method = a)$p.value
    expect_equal(t1$`p adj`, ref[!is.na(ref)], info = a)
    w1 <- suppressWarnings(pairwise_table(y, g, "wilcox", a))
    refw <- suppressWarnings(stats::pairwise.wilcox.test(y, g, p.adjust.method = a)$p.value)
    expect_equal(w1$`p adj`, refw[!is.na(refw)], info = a)
  }
  expect_equal(t1$Comparison, c("versicolor-setosa", "virginica-setosa", "virginica-versicolor"))
  expect_equal(t1$Difference[1], mean(y[g == "versicolor"]) - mean(y[g == "setosa"]))
})

test_that("anova post-hoc method and adjustment are honoured", {
  d <- apply_types(s$ToothGrowth$data, c(dose = "categorical"))
  r <- calc_anova(d, "len", c("supp", "dose"), posthoc_method = "t", adjust = "bonferroni")
  expect_null(r$tukey)
  expect_equal(unique(r$pairwise$Term), c("supp", "dose"))
  ref <- stats::pairwise.t.test(d$len, d$dose, p.adjust.method = "bonferroni")$p.value
  expect_equal(r$pairwise$`p adj`[r$pairwise$Term == "dose"], ref[!is.na(ref)])
  expect_null(calc_anova(d, "len", "dose", posthoc = FALSE, posthoc_method = "t")$pairwise)
  expect_false(is.null(calc_anova(d, "len", "dose")$tukey))   # default stays Tukey
  expect_equal(calc_anova(d, "len", "dose", adjust = "nonsense")$adjust, "holm")
})

test_that("anova matches aov and Tukey", {
  d <- apply_types(s$ToothGrowth$data, c(dose = "categorical"))
  r <- calc_anova(d, "len", c("supp", "dose"), interaction = TRUE)
  ref <- summary(stats::aov(len ~ supp + dose + supp:dose, d))[[1]]
  expect_equal(r$anova$F[1:3], round(ref$`F value`[1:3], 4))
  expect_equal(nrow(r$tukey[r$tukey$Term == "dose", ]), 3L)
  expect_error(calc_anova(d, "len", c("supp", "dose", "supp")), "at most 2")
  expect_null(calc_anova(d, "len", "supp", posthoc = FALSE)$tukey)
})

test_that("regression and correlation match lm and cor", {
  r <- calc_regression(mt, "mpg", c("wt", "hp"))
  expect_equal(r$coefs$Estimate, round(unname(stats::coef(stats::lm(mpg ~ wt + hp, mt))), 4))
  expect_equal(r$r2, summary(stats::lm(mpg ~ wt + hp, mt))$r.squared)
  c1 <- calc_correlation(mt, c("mpg", "wt", "hp"), "spearman")
  expect_equal(c1$matrix["mpg", "wt"], stats::cor(mt$mpg, mt$wt, method = "spearman"))
  expect_error(calc_correlation(mt, "mpg"), "two numeric")
  expect_error(calc_correlation(mt, c("mpg", "car")), "numeric")
})

test_that("clustering is reproducible and restores the RNG", {
  set.seed(5); before <- runif(1); set.seed(5)
  a <- calc_clustering(ir, c("Sepal.Length", "Petal.Length"), k = 3, seed = 42)
  expect_equal(runif(1), before)
  b <- calc_clustering(ir, c("Sepal.Length", "Petal.Length"), k = 3, seed = 42)
  expect_equal(a$fit$cluster, b$fit$cluster)
  expect_equal(sum(a$profile$Size), 150L)
  expect_equal(nrow(a$assign), 150L)
  expect_error(calc_clustering(ir, "Sepal.Length"), "two numeric")
  expect_error(calc_clustering(ir, c("Sepal.Length", "Petal.Length"), k = 1), "at least 2")
})

# ---- methods text (written from the actual run) ----

methods_of <- function(id, roles, opts, data) {
  paste(get_analysis(id)@run(data, roles, opts)@methods, collapse = " ")
}

test_that("AnalysisResult has no methods text unless an analysis provides it", {
  expect_length(AnalysisResult()@methods, 0L)
  expect_equal(methods_and(c("a", "b", "c")), "a, b, and c")
  expect_equal(methods_and(c("a", "b")), "a and b")
  expect_equal(methods_and("a"), "a")
})

test_that("every analysis describes what it did, using the real settings", {
  tg <- apply_types(datasets::ToothGrowth)
  ir <- apply_types(datasets::iris)
  mt <- apply_types(datasets::mtcars[, c("mpg", "wt", "hp")])

  m <- methods_of("descriptives", list(vars = c("len", "supp"), group = character()),
                  list(stats = "mean"), tg)
  expect_match(m, "numeric variable len, the mean was computed")
  expect_match(m, "categorical variable supp was summarised by counts and percentages")

  m <- methods_of("tests", list(x = "len", y = "supp"),
                  list(test = "t2", conf = 0.9, alternative = "less", var_equal = FALSE), tg)
  expect_match(m, "Welch's two-sample t-test")
  expect_match(m, "one-sided (less)", fixed = TRUE)
  expect_match(m, "90% confidence intervals", fixed = TRUE)
  expect_match(m, "α = 0.1", fixed = TRUE)
  expect_match(m, "60 complete observations")
  expect_match(methods_of("tests", list(x = "len", y = "supp"),
                          list(test = "t2", var_equal = TRUE), tg), "Student's two-sample t-test")
  # R's own name for this test differs between versions (tied data), so ask R.
  wilcox_method <- suppressWarnings(stats::wilcox.test(len ~ supp, data = tg))$method
  expect_match(methods_of("tests", list(x = "len", y = "supp"), list(test = "wilcox"), tg),
               wilcox_method, fixed = TRUE)
  expect_match(methods_of("tests", list(x = "len"), list(test = "shapiro"), tg), "Shapiro-Wilk")
  expect_match(methods_of("tests", list(x = "Species", y = "Species"), list(test = "chisq"), ir),
               "chi-square test of independence")

  m <- methods_of("anova", list(response = "len", factors = "supp"), list(alpha = 0.01), tg)
  expect_match(m, "one-way analysis of variance")
  expect_match(m, "confidence level of 99%")
  expect_match(m, "Kruskal-Wallis")
  m2 <- methods_of("anova", list(response = "len", factors = c("supp", "dose")),
                   list(interaction = TRUE, posthoc = FALSE), apply_types(transform(tg, dose = factor(dose))))
  expect_match(m2, "two-way")
  expect_match(m2, "including their interaction")
  expect_no_match(m2, "Tukey")
  expect_no_match(m2, "Kruskal")

  expect_match(methods_of("regression", list(response = character(), predictors = c("mpg", "wt", "hp")),
                          list(method = "spearman"), mt), "Spearman's rank")
  expect_match(methods_of("regression", list(response = character(), predictors = c("mpg", "wt")),
                          list(method = "pearson", conf = 0.9), mt), "90% confidence intervals are based on Fisher")
  m <- methods_of("regression", list(response = "Sepal.Length", predictors = c("Petal.Length", "Species")),
                  list(conf = 0.95), ir)
  expect_match(m, "multiple linear regression")
  expect_match(m, "Species (reference: setosa)", fixed = TRUE)
  expect_match(methods_of("regression", list(response = "mpg", predictors = "wt"), list(), mt),
               "simple linear regression")

  m <- methods_of("clustering", list(vars = c("Sepal.Length", "Petal.Length")),
                  list(k = 3, nstart = 10, seed = 7, standardize = FALSE), ir)
  expect_match(m, "k = 3 clusters")
  expect_no_match(m, "standardised")
  expect_match(m, "best of 10 random starts")
  expect_match(m, "random seed 7")
})

test_that("visualisation prepares each chart type and rejects wrong variable types", {
  tg <- apply_types(datasets::ToothGrowth)
  tg$len[3] <- NA
  sc <- calc_visualisation(tg, "scatter", "dose", "len", "supp")
  expect_equal(sc$n, 59L)
  expect_equal(sc$dropped, 1L)
  expect_equal(sum(sc$summary$N), 59L)
  ln <- calc_visualisation(tg, "line", "dose", "len")
  expect_false(is.unsorted(ln$d$x))
  bar <- calc_visualisation(tg, "bar", "supp", "len", stat = "mean")
  expect_equal(unname(bar$table[["OJ"]]), mean(tg$len[tg$supp == "OJ"], na.rm = TRUE))
  cnt <- calc_visualisation(tg, "bar", "supp")
  expect_equal(as.numeric(cnt$table), as.numeric(table(tg$supp)))
  grp <- calc_visualisation(tg, "bar", "supp", group = "supp")
  expect_equal(dim(grp$table), c(2L, 2L))
  pie <- calc_visualisation(tg, "pie", "supp")
  expect_equal(sum(pie$summary$Percent), 100)
  # box plot accepts the numeric variable on either axis
  b1 <- calc_visualisation(tg, "box", "len", "supp")
  b2 <- calc_visualisation(tg, "box", "supp", "len")
  expect_equal(b1$summary, b2$summary)
  expect_equal(b1$ylab, "len")
  expect_error(calc_visualisation(tg, "scatter", "supp", "len"), "numeric")
  expect_error(calc_visualisation(tg, "scatter", "len"), "numeric")
  expect_error(calc_visualisation(tg, "pie", "len"), "categorical")
  expect_error(calc_visualisation(tg, "box", "supp"), "numeric")
  neg <- data.frame(g = c("a", "b"), v = c(-1, 2))
  expect_error(calc_visualisation(apply_types(neg), "pie", "g", "v"), "negative")
})
