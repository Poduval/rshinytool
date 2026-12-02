tricky_data <- function() {
  data.frame(
    id = 1:5,
    x = c(1.5, NA, 3.25, 1e-10, 123456789.123),
    s = c("a", "NA", NA, "café über", "q\"uote,comma"),
    ok = c(TRUE, NA, FALSE, TRUE, TRUE),
    g = factor(c("lo", "hi", NA, "lo", "hi"), levels = c("lo", "mid", "hi")),
    o = factor(c("a", "b", "a", "b", "a"), levels = c("a", "b"), ordered = TRUE),
    stringsAsFactors = FALSE
  )
}

demo_project <- function() {
  p <- Project(tricky_data(), "My study", "tricky", overrides = c(id = "categorical"))
  p <- project_add_chapter(p, "Males", Filter(list(
    FilterCondition("g", "in", c("lo", "hi")), FilterCondition("x", ">", 1)), "or"))
  cid <- p@chapters[[1]]@id
  p <- project_add_item(p, cid, Item("analysis", "descriptives", title = "Overview",
    roles = list(vars = c("x", "s"), group = character()),
    opts = list(stats = c("n", "mean"), digits = 2, flag = TRUE, nothing = NULL,
                nested = list(a = 1L, b = c(0.5, NA))),
    popts = list(bins = 15)))
  project_add_item(p, cid, Item("note", text = "Check \"outliers\"\nnext line"))
}

test_that("a project survives a save/load round trip, compressed or plain", {
  p <- demo_project()
  for (compress in c(TRUE, FALSE)) {
    f <- tempfile(fileext = ".ssproj")
    expect_equal(save_project(p, f, compress = compress), normalizePath(f))
    q <- expect_no_warning(load_project(f))
    expect_equal(q@data, p@data)
    expect_identical(q@data_hash, p@data_hash)
    expect_identical(q@overrides, p@overrides)
    expect_identical(c(q@name, q@data_name, q@counter), c(p@name, p@data_name, p@counter))
    expect_equal(filter_to_list(q@chapters[[1]]@filter), filter_to_list(p@chapters[[1]]@filter))
    expect_equal(q@chapters[[1]]@items, p@chapters[[1]]@items)
    expect_identical(q@chapters[[1]]@items[[1]]@roles$group, character())
  }
})

test_that("non-finite numbers, integers and names are preserved", {
  d <- data.frame(v = c(Inf, -Inf, NaN, NA, 2))
  q <- load_project({ f <- tempfile(); save_project(Project(d), f); f })
  expect_identical(q@data$v, d$v)
  v <- c(a = 1L, b = NA)
  expect_identical(decode_value(jsonlite::fromJSON(
    jsonlite::toJSON(encode_value(v), auto_unbox = TRUE, null = "null", na = "null"),
    simplifyVector = FALSE)), v)
})

test_that("a reloaded project resolves to the same results and cache keys", {
  p <- Project(datasets::ToothGrowth, "tg", "ToothGrowth")
  p <- project_add_chapter(p, "VC", Filter(list(FilterCondition("supp", "==", "VC"))))
  cid <- p@chapters[[1]]@id
  p <- project_add_item(p, cid, Item("analysis", "descriptives",
    roles = list(vars = "len"), opts = list(stats = c("n", "mean"), digits = 2)))
  iid <- p@chapters[[1]]@items[[1]]@id
  f <- tempfile(fileext = ".ssproj")
  save_project(p, f)
  q <- load_project(f)
  a <- resolve_item(p, cid, iid)
  b <- resolve_item(q, cid, iid)
  expect_equal(b$status, "ok")
  expect_identical(a$key, b$key)
  expect_equal(a$result@tables, b$result@tables)
})

test_that("files that are not projects, or are damaged or too new, are refused clearly", {
  expect_error(load_project(tempfile()), "not found")
  bad <- tempfile(); writeLines("hello", bad)
  expect_error(load_project(bad), "not a STATS Studio project")
  other <- tempfile(); writeLines('{"format": "something-else"}', other)
  expect_error(load_project(other), "not a STATS Studio project")

  f <- tempfile(); save_project(demo_project(), f, compress = FALSE)
  txt <- paste(readLines(f, warn = FALSE), collapse = "\n")
  newer <- tempfile()
  writeLines(sub('"schema_version":3', '"schema_version":99', txt, fixed = TRUE), newer)
  expect_error(load_project(newer), "newer version")
  noversion <- tempfile()
  writeLines(sub('"schema_version":3,', "", txt, fixed = TRUE), noversion)
  expect_error(load_project(noversion), "damaged")
  broken <- tempfile()
  writeLines(sub('"type":["analysis"]', '"type":["weird"]', txt, fixed = TRUE), broken)
  expect_error(load_project(broken), "damaged")
})

test_that("tampered data is detected on load", {
  f <- tempfile(); save_project(demo_project(), f, compress = FALSE)
  txt <- paste(readLines(f, warn = FALSE), collapse = "\n")
  g <- tempfile(); writeLines(sub("3.25", "9.99", txt, fixed = TRUE), g)
  expect_warning(load_project(g), "no longer matches")
})

test_that("saving never destroys the previous file when it fails", {
  p <- demo_project()
  f <- tempfile(fileext = ".ssproj")
  save_project(p, f)
  before <- readBin(f, "raw", file.size(f))
  p@data$d <- as.Date("2024-01-01") + 0:4
  expect_error(save_project(p, f), "Column \"d\".*cannot be saved")
  expect_identical(readBin(f, "raw", file.size(f)), before)
  expect_length(list.files(dirname(f), pattern = "^\\.ssproj-"), 0L)
  expect_error(save_project(p, file.path(tempfile(), "x.ssproj")), "does not exist")
})
