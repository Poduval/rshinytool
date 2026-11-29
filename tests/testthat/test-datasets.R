test_that("the data library lists every data set with measured facts", {
  lib <- dataset_library()
  expect_gte(nrow(lib), 30)
  expect_false(anyDuplicated(lib$id) > 0)
  expect_true(all(lib$rows > 0 & lib$cols > 0))
  expect_true(all(lib$numeric + lib$categorical == lib$cols))
  expect_true(all(lib$rows <= 1000))  # small and medium only
  expect_true(all(nzchar(lib$about)) && all(nzchar(lib$good_for)))
})

test_that("every library data set loads as a plain data frame the app can type", {
  for (id in dataset_library()$id) {
    df <- load_library_dataset(id)
    expect_identical(class(df), "data.frame", info = id)
    expect_false(any(vapply(df, is.ordered, logical(1))), info = id)
    expect_no_error(profile_data(apply_types(df)))
  }
  expect_null(load_library_dataset("no_such_data"))
  expect_true("name" %in% names(load_library_dataset("mtcars")))
})

test_that("the library filter searches text and field", {
  lib <- dataset_library()
  expect_equal(nrow(filter_library(lib)), nrow(lib))
  expect_true("iris" %in% filter_library(lib, "IRIS")$id)
  expect_true(all(filter_library(lib, "", "Medicine")$field == "Medicine"))
  expect_equal(nrow(filter_library(lib, "zzzzqq")), 0L)
})

test_that("the datasets page starts a project and is reachable without data", {
  state <- studio_state()
  expect_true("datasets" %in% studio_views())
  shiny::testServer(mod_datasets_server, args = list(state = state), {
    session$setInputs(query = "ToothGrowth", field = "all")
    expect_equal(shown()$id, "ToothGrowth")
    session$setInputs(use_ToothGrowth = 1)
    expect_true(state$has_data())
    expect_equal(nrow(state$data()), 60L)
  })
})
