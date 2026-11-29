test_that("tools are S7 objects with the expected defaults", {
  tool <- StatStudioApp()
  expect_true(S7::S7_inherits(tool, StudioApp))
  expect_equal(tool@app_dir, "stat-studio")
})

test_that("StudioApp validates its properties", {
  expect_error(StudioApp(title = "x", app_dir = ""), "non-empty")
  expect_error(StudioApp(title = c("a", "b"), app_dir = "x"), "single string")
})

test_that("format and print methods work", {
  expect_match(format(StatStudioApp()), "STATS Studio")
  expect_output(print(StatStudioApp()), "stat-studio")
})

test_that("run_app errors for a missing app", {
  expect_error(run_app(StudioApp(title = "x", app_dir = "nope")), "not found")
})
