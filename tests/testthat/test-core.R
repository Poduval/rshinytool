test_that("read_upload sniffs delimiters and decimal commas", {
  f <- withr_tmp <- tempfile(fileext = ".csv")
  writeLines(c("name;score;group", "Ann;1,5;a", "Bob;2,5;b", "Cy;;a"), f)
  d <- read_upload(f)
  expect_equal(names(d), c("name", "score", "group"))
  expect_equal(d$score, c(1.5, 2.5, NA))

  f2 <- tempfile(fileext = ".txt")
  writeLines(c("a\tb", "1\t2", "3\t4"), f2)
  expect_equal(read_upload(f2)$b, c(2, 4))

  f3 <- tempfile(fileext = ".csv")
  writeLines(c("a b,c-d", "1,2"), f3)
  expect_equal(names(read_upload(f3)), c("a.b", "c.d"))
})

test_that("read_upload errors on an empty file", {
  f <- tempfile(); writeLines(character(), f)
  expect_error(read_upload(f), "empty")
})

test_that("type detection, overrides and profiling work", {
  d <- data.frame(x = c(1, 2, 3), g = c("a", "b", "a"), n = c("1", "2", "3"),
                  stringsAsFactors = FALSE)
  t <- apply_types(d)
  expect_true(is.factor(t$g) && is.numeric(t$x))
  expect_equal(detect_type(t$n), "categorical")
  t2 <- apply_types(d, c(n = "numeric", x = "categorical"))
  expect_true(is.numeric(t2$n) && is.factor(t2$x))
  # impossible conversion is ignored
  expect_true(is.factor(apply_types(d, c(g = "numeric"))$g))
  p <- profile_data(t)
  expect_equal(p$name, names(d))
  expect_equal(dataset_info(t)$rows, 3L)
  expect_equal(cols_of_type(t, "numeric"), "x")
})

test_that("validate_roles reports missing, multiple and wrongly typed variables", {
  a <- get_analysis("anova")
  d <- apply_types(datasets::ToothGrowth)
  expect_length(validate_roles(a, list(response = "len", factors = "supp"), d), 0L)
  expect_match(validate_roles(a, list(), d)[1], "Response")
  expect_match(validate_roles(a, list(response = c("len", "dose"), factors = "supp"), d)[1], "single")
  expect_match(validate_roles(a, list(response = "supp", factors = "supp"), d)[1], "numeric")
  expect_match(validate_roles(a, list(response = "nope", factors = "supp"), d)[1], "not in the data")
})

test_that("formatting and seed helpers behave", {
  expect_equal(fmt_p(c(0.5, 0.00001, NA)), c("0.5000", "<0.0001", "NA"))
  expect_match(interpret_p(0.001), "significant evidence")
  expect_match(interpret_p(0.5), "no statistically")
  expect_equal(deparse(make_formula("a b", c("c d", "e"))), "`a b` ~ `c d` + e")
  set.seed(1); a <- runif(1); set.seed(1)
  with_seed(99, runif(1))
  expect_equal(runif(1), a)
  expect_equal(opt_num(list(k = NA), "k", 3), 3)
  expect_true(opt_flag(list(), "x", TRUE))
})
