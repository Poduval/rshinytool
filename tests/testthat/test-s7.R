test_that("tools are S7 objects with the expected defaults", {
  tool <- HelloWorldTool()
  expect_true(S7::S7_inherits(tool, ShinyTool))
  expect_equal(tool@app_dir, "hello-world")
  expect_equal(KmeansTool()@app_dir, "k-means-clustering")
})

test_that("ShinyTool validates its properties", {
  expect_error(ShinyTool(title = "x", app_dir = ""), "non-empty")
  expect_error(ShinyTool(title = c("a", "b"), app_dir = "x"), "single string")
})

test_that("format and print methods work", {
  expect_match(format(HelloWorldTool()), "Hello world")
  expect_output(print(KmeansTool()), "k-means-clustering")
})

test_that("run_app errors for a missing app", {
  expect_error(run_app(ShinyTool(title = "x", app_dir = "nope")), "not found")
})
