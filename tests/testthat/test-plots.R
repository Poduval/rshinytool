test_that("every plot of every analysis draws without error and restores par()", {
  s <- sample_datasets()
  tg <- apply_types(s$ToothGrowth$data)
  ir <- apply_types(s$iris$data)
  mt <- apply_types(s$mtcars$data)
  mt$gear <- factor(mt$gear)
  cases <- list(
    run_descriptives(ir, list(vars = c("Sepal.Length", "Species"), group = "Species"),
                     list(stats = c("n", "mean"))),
    run_descriptives(ir, list(vars = c("Sepal.Length", "Petal.Length")), list(stats = "mean")),
    run_tests(tg, list(x = "len", y = "supp"), list(test = "t2")),
    run_tests(ir, list(x = "Sepal.Length"), list(test = "t1")),
    run_tests(ir, list(x = "Sepal.Length", y = "Sepal.Width"), list(test = "tpair")),
    run_tests(mt, list(x = "cyl", y = "gear"), list(test = "chisq")),
    run_tests(ir, list(x = "Sepal.Length", y = "Species"), list(test = "kruskal")),
    run_tests(ir, list(x = names(ir)[1:4], y = "Species"), list(test = "kruskal", adjust = "BH")),
    run_tests(mt, list(x = "cyl", y = "gear"), list(test = "fisher")),
    run_tests(mt, list(x = "gear", y = "gear"), list(test = "mcnemar")),
    run_anova(apply_types(s$ToothGrowth$data, c(dose = "categorical")),
              list(response = "len", factors = "dose"), list(posthoc_method = "wilcox", adjust = "holm")),
    run_anova(apply_types(s$ToothGrowth$data, c(dose = "categorical")),
              list(response = "len", factors = c("supp", "dose")), list(interaction = TRUE)),
    run_regression(mt, list(response = "mpg", predictors = "wt"), list()),
    run_regression(mt, list(response = "mpg", predictors = c("wt", "hp")), list()),
    run_regression(mt, list(predictors = c("mpg", "wt", "hp")), list()),
    run_clustering(ir, list(vars = c("Sepal.Length", "Petal.Length")), list(k = 3)),
    run_clustering(ir, list(vars = names(ir)[1:4]), list(k = 3)),
    run_visualisation(tg, list(x = "dose", y = "len", group = "supp"), list(type = "scatter")),
    run_visualisation(tg, list(x = "dose", y = "len"), list(type = "line")),
    run_visualisation(tg, list(x = "supp", y = "len", group = "supp"), list(type = "bar", stat = "mean")),
    run_visualisation(tg, list(x = "supp"), list(type = "pie")),
    run_visualisation(tg, list(x = "len", y = "supp"), list(type = "box")),
    run_visualisation(tg, list(x = "len"), list(type = "box"))
  )
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  for (res in cases) {
    for (nm in names(res@plots)) {
      graphics::par(mfrow = c(1, 1))
      before <- graphics::par("mar")
      expect_no_error(res@plots[[nm]](res, list()))
      expect_equal(graphics::par("mar"), before, info = nm)
    }
  }
})
