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
