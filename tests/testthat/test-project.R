tg <- function() {
  d <- datasets::ToothGrowth
  d$dose <- factor(d$dose)
  d
}

test_that("filters select rows, treat NA as non-matching and drop unused levels", {
  d <- data.frame(sex = factor(c("m", "f", "m", NA)), age = c(20, 30, NA, 50))
  f <- function(...) Filter(list(FilterCondition(...)))
  expect_equal(nrow(apply_filter(d, f("sex", "==", "m"))), 2L)
  expect_equal(nrow(apply_filter(d, f("sex", "!=", "m"))), 1L)   # NA sex is not "!= m"
  expect_equal(apply_filter(d, f("age", ">", 25))$age, c(30, 50))
  expect_equal(nrow(apply_filter(d, f("sex", "in", c("m", "f")))), 3L)
  expect_equal(nrow(apply_filter(d, f("age", "is_na"))), 1L)
  expect_equal(levels(apply_filter(d, f("sex", "==", "f"))$sex), "f")

  both <- Filter(list(FilterCondition("sex", "==", "m"), FilterCondition("age", ">", 25)))
  expect_equal(nrow(apply_filter(d, both)), 0L)
  either <- Filter(list(FilterCondition("sex", "==", "m"), FilterCondition("age", ">", 25)), "or")
  expect_equal(nrow(apply_filter(d, either)), 4L)  # sex m: rows 1,3; age > 25: rows 2,4
})

test_that("filter problems are reported instead of crashing", {
  d <- data.frame(sex = factor(c("m", "f")), age = c(20, 30))
  expect_match(filter_problems(Filter(list(FilterCondition("zzz", "==", 1))), d), "not in the data")
  expect_match(filter_problems(Filter(list(FilterCondition("sex", ">", 1))), d), "numeric")
  expect_match(filter_problems(Filter(list(FilterCondition("age", ">", "abc"))), d), "number")
  expect_match(filter_problems(Filter(list(FilterCondition("sex", "==", NULL))), d), "value")
  expect_error(apply_filter(d, Filter(list(FilterCondition("zzz", "==", 1)))), "not in the data")
  expect_length(filter_problems(Filter(), d), 0L)
})

test_that("filters are described in words and survive a list round trip", {
  f <- Filter(list(FilterCondition("sex", "==", "male"), FilterCondition("age", ">=", 18)))
  expect_equal(describe_filter(f), "sex = male and age ≥ 18")
  expect_equal(describe_filter(Filter()), "No filter")
  expect_equal(filter_to_list(filter_from_list(filter_to_list(f))), filter_to_list(f))
})

test_that("project edits return modified copies with stable ids", {
  p0 <- Project(tg(), "demo", "ToothGrowth")
  p <- project_add_chapter(p0, "Overall")
  expect_length(p0@chapters, 0L)           # original untouched
  cid <- p@chapters[[1]]@id
  p <- project_add_item(p, cid, Item("analysis", "descriptives",
                                     roles = list(vars = "len")))
  p <- project_add_item(p, cid, Item("note", text = "Remember to check outliers"))
  ids <- vapply(p@chapters[[1]]@items, function(i) i@id, character(1))
  expect_equal(length(unique(c(cid, ids))), 3L)

  p <- project_update_item(p, cid, ids[[1]], roles = list(vars = c("len", "dose")))
  expect_equal(project_get_item(p, cid, ids[[1]])@roles$vars, c("len", "dose"))
  expect_error(project_update_item(p, cid, ids[[1]], id = "x"), "Cannot change")
  expect_error(project_get_chapter(p, "nope"), "No chapter")

  p <- project_remove_item(p, cid, ids[[2]])
  expect_length(project_get_chapter(p, cid)@items, 1L)
})

test_that("duplicating a chapter copies items with new ids and keeps order", {
  p <- Project(tg())
  p <- project_add_chapter(p, "A")
  a <- p@chapters[[1]]@id
  p <- project_add_item(p, a, Item("analysis", "descriptives", roles = list(vars = "len")))
  p <- project_add_chapter(p, "B")
  p <- project_duplicate_chapter(p, a)
  expect_equal(vapply(p@chapters, function(ch) ch@title, character(1)), c("A", "A (copy)", "B"))
  all_ids <- unlist(lapply(p@chapters, function(ch) c(ch@id, vapply(ch@items, function(i) i@id, character(1)))))
  expect_equal(anyDuplicated(all_ids), 0L)
})

test_that("an item resolves against the chapter's filtered data", {
  p <- Project(tg())
  p <- project_add_chapter(p, "VC only", Filter(list(FilterCondition("supp", "==", "VC"))))
  cid <- p@chapters[[1]]@id
  p <- project_add_item(p, cid, Item("analysis", "descriptives",
                                     roles = list(vars = "len"),
                                     opts = list(stats = c("n", "mean"))))
  iid <- p@chapters[[1]]@items[[1]]@id
  r <- resolve_item(p, cid, iid)
  expect_equal(r$status, "ok")
  expect_equal(r$n_kept, 30L)
  expect_equal(r$n_total, 60L)
  expect_equal(r$filter_text, "supp = VC")
  expect_equal(r$result@payload$data$supp |> unique() |> as.character(), "VC")
})

test_that("same analysis in two chapters gives different results per filter", {
  p <- Project(tg())
  p <- project_add_chapter(p, "VC", Filter(list(FilterCondition("supp", "==", "VC"))))
  vc <- p@chapters[[1]]@id
  p <- project_add_item(p, vc, Item("analysis", "descriptives", roles = list(vars = "len"),
                                    opts = list(stats = "mean")))
  p <- project_duplicate_chapter(p, vc, "OJ")
  oj <- p@chapters[[2]]@id
  p <- project_set_chapter(p, oj, filter = Filter(list(FilterCondition("supp", "==", "OJ"))))
  res <- lapply(p@chapters, function(ch) resolve_item(p, ch@id, ch@items[[1]]@id))
  expect_true(all(vapply(res, function(r) r$status == "ok", logical(1))))
  expect_false(identical(res[[1]]$key, res[[2]]$key))
  m <- vapply(res, function(r) r$result@tables[["Numeric summary"]]$Mean[[1]], numeric(1))
  d <- tg()
  expect_equal(m, c(mean(d$len[d$supp == "VC"]), mean(d$len[d$supp == "OJ"])), tolerance = 0.01)  # engine rounds to 2 dp
})

test_that("resolve_item reports problems as statuses, never errors", {
  p <- Project(tg())
  p <- project_add_chapter(p, "Bad")
  cid <- p@chapters[[1]]@id
  add <- function(p, ...) project_add_item(p, cid, Item("analysis", ...))
  p <- add(p, "descriptives", roles = list(vars = character()))
  p <- add(p, "descriptives", roles = list(vars = "len"), opts = list(stats = "mean"))
  p <- add(p, "tests", roles = list(x = "len", y = "supp"), opts = list(test = "chisq"))
  p <- project_add_item(p, cid, Item("note", text = "hi"))
  p <- project_add_item(p, cid, Item("analysis", "no-such-analysis"))
  ids <- vapply(p@chapters[[1]]@items, function(i) i@id, character(1))
  st <- function(p, i) resolve_item(p, cid, ids[[i]])$status

  expect_equal(st(p, 1), "incomplete")
  expect_equal(st(p, 2), "ok")
  expect_equal(st(p, 3), "error")
  expect_equal(st(p, 4), "note")
  expect_equal(st(p, 5), "error")

  p <- project_set_chapter(p, cid, filter = Filter(list(FilterCondition("zzz", "==", 1))))
  expect_equal(st(p, 2), "filter_error")
  p <- project_set_chapter(p, cid, filter = Filter(list(FilterCondition("len", ">", 1000))))
  expect_equal(st(p, 2), "empty")
})

test_that("the cache is reused until spec, filter or data change", {
  p <- Project(tg())
  p <- project_add_chapter(p, "C")
  cid <- p@chapters[[1]]@id
  p <- project_add_item(p, cid, Item("analysis", "descriptives", roles = list(vars = "len"),
                                     opts = list(stats = "mean")))
  iid <- p@chapters[[1]]@items[[1]]@id
  cache <- new_result_cache()
  r1 <- resolve_item(p, cid, iid, cache)
  r2 <- resolve_item(p, cid, iid, cache)
  expect_identical(r1$key, r2$key)
  expect_identical(r1$result, r2$result)
  expect_length(ls(cache), 1L)

  p2 <- project_update_item(p, cid, iid, roles = list(vars = c("len", "dose")))
  expect_false(identical(resolve_item(p2, cid, iid, cache)$key, r1$key))
  p3 <- project_set_chapter(p, cid, filter = Filter(list(FilterCondition("supp", "==", "OJ"))))
  expect_false(identical(resolve_item(p3, cid, iid, cache)$key, r1$key))
  p4 <- Project(tg()[-1, ]); p4@chapters <- p@chapters
  expect_false(identical(resolve_item(p4, cid, iid, cache)$key, r1$key))
})

test_that("data hash depends on content, not identity", {
  expect_equal(hash_data(tg()), hash_data(tg()))
  d <- tg(); d$len[1] <- d$len[1] + 1
  expect_false(hash_data(d) == hash_data(tg()))
})

test_that("items and chapters move up and down, clamp at the ends and keep their ids", {
  p <- Project(tg())
  p <- project_add_chapter(p, "A"); p <- project_add_chapter(p, "B"); p <- project_add_chapter(p, "C")
  a <- p@chapters[[1]]@id
  for (txt in c("one", "two", "three")) p <- project_add_item(p, a, Item("note", text = txt))
  texts <- function(p) vapply(project_get_chapter(p, a)@items, function(i) i@text, "")
  titles <- function(p) vapply(p@chapters, function(ch) ch@title, "")
  ids <- vapply(project_get_chapter(p, a)@items, function(i) i@id, "")

  p2 <- project_move_item(p, a, ids[[1]], 1L)
  expect_equal(texts(p2), c("two", "one", "three"))
  expect_equal(texts(project_move_item(p2, a, ids[[1]], 1L)), c("two", "three", "one"))
  expect_equal(texts(project_move_item(p, a, ids[[1]], -1L)), texts(p))   # already first
  expect_equal(texts(project_move_item(p, a, ids[[3]], 1L)), texts(p))    # already last
  expect_equal(project_get_item(p2, a, ids[[1]])@text, "one")             # ids stay with items
  expect_equal(texts(p), c("one", "two", "three"))                         # original untouched

  expect_equal(titles(project_move_chapter(p, a, 1L)), c("B", "A", "C"))
  expect_equal(titles(project_move_chapter(p, a, -1L)), c("A", "B", "C"))
  expect_error(project_move_item(p, a, "i99", 1L), "No item")
  expect_error(project_move_chapter(p, "c99", 1L), "No chapter")
})

test_that("moving does not change results or cache keys", {
  p <- Project(tg())
  p <- project_add_chapter(p, "C")
  cid <- p@chapters[[1]]@id
  p <- project_add_item(p, cid, Item("analysis", "descriptives", roles = list(vars = "len"),
                                     opts = list(stats = "mean", digits = 2)))
  p <- project_add_item(p, cid, Item("note", text = "n"))
  i1 <- p@chapters[[1]]@items[[1]]@id
  cache <- new_result_cache()
  k1 <- resolve_item(p, cid, i1, cache)$key
  k2 <- resolve_item(project_move_item(p, cid, i1, 1L), cid, i1, cache)$key
  expect_identical(k1, k2)
  expect_length(ls(cache), 1L)
})

test_that("a moved item survives save and load in its new position", {
  p <- Project(tg())
  p <- project_add_chapter(p, "C")
  cid <- p@chapters[[1]]@id
  for (txt in c("a", "b")) p <- project_add_item(p, cid, Item("note", text = txt))
  p <- project_move_item(p, cid, p@chapters[[1]]@items[[1]]@id, 1L)
  f <- tempfile(); save_project(p, f)
  q <- load_project(f)
  expect_equal(vapply(q@chapters[[1]]@items, function(i) i@text, ""), c("b", "a"))
})

test_that("an item moves to another chapter, keeps its id and uses the new chapter's rows", {
  p <- Project(tg())
  p <- project_add_chapter(p, "All")
  p <- project_add_chapter(p, "VC", Filter(list(FilterCondition("supp", "==", "VC"))))
  a <- p@chapters[[1]]@id; b <- p@chapters[[2]]@id
  p <- project_add_item(p, a, Item("analysis", "descriptives", roles = list(vars = "len"),
                                   opts = list(stats = "n", digits = 0)))
  p <- project_add_item(p, a, Item("note", text = "stays"))
  p <- project_add_item(p, b, Item("note", text = "already here"))
  iid <- p@chapters[[1]]@items[[1]]@id
  cache <- new_result_cache()
  before <- resolve_item(p, a, iid, cache)
  expect_equal(before$n_kept, 60L)

  q <- project_move_item_to_chapter(p, a, iid, b)
  expect_equal(vapply(project_get_chapter(q, a)@items, function(i) i@text, ""), "stays")
  expect_equal(vapply(project_get_chapter(q, b)@items, function(i) i@id, "")[[2]], iid)  # appended
  after <- resolve_item(q, b, iid, cache)
  expect_equal(after$status, "ok")
  expect_equal(after$n_kept, 30L)
  expect_false(identical(before$key, after$key))      # different subset, so recomputed
  expect_error(project_get_item(q, a, iid), "No item")
  expect_length(p@chapters[[1]]@items, 2L)             # original untouched

  expect_identical(project_move_item_to_chapter(p, a, iid, a), p)
  expect_error(project_move_item_to_chapter(p, a, "i99", b), "No item")
  expect_error(project_move_item_to_chapter(p, a, iid, "c99"), "No chapter")
})

test_that("project_reorder_chapters sets the order and refuses bad id lists", {
  p <- project_add_chapter(project_add_chapter(Project(tg()), "B"), "C")
  ids <- vapply(p@chapters, function(ch) ch@id, character(1))
  q <- project_reorder_chapters(p, rev(ids))
  expect_equal(vapply(q@chapters, function(ch) ch@id, character(1)), rev(ids))
  expect_error(project_reorder_chapters(p, ids[-1]), "every chapter")
  expect_error(project_reorder_chapters(p, c(ids[1], ids[1], ids[2])), "every chapter")
})
