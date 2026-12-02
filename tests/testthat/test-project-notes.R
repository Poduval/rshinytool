test_that("a note is Markdown with its line breaks kept and headings moved down", {
  html <- note_html("# Findings\n**strong** and\nnext line\n\n- one\n- two\n\n| a | b |\n|---|---|\n| 1 | 2 |")
  expect_match(html, "<h4>Findings</h4>", fixed = TRUE)
  expect_match(html, "<strong>strong</strong> and<br />", fixed = TRUE)
  expect_match(html, "<li>one</li>", fixed = TRUE)
  expect_match(html, "<table>", fixed = TRUE)
  expect_match(note_html("###### deep"), "<h6>deep</h6>", fixed = TRUE)
  expect_match(note_html("naïve × café"), "naïve × café", fixed = TRUE)
})

test_that("a note cannot inject HTML, scripted links or remote content", {
  html <- note_html("<script>alert(1)</script>\n\n<img src=x onerror=alert(1)>\n\na < b `<i>`")
  expect_no_match(html, "<script|<img|<i>")
  expect_match(html, "&lt;script&gt;alert(1)&lt;/script&gt;", fixed = TRUE)
  expect_match(html, "<code>&lt;i&gt;</code>", fixed = TRUE)
  links <- note_html(paste("[a](javascript:alert(1)) [b](JaVaScRiPt:x) [c](data:text/html,y)",
                           "[d](https://example.org) [e](#ch-c1) [f](mailto:x@example.org)"))
  expect_no_match(links, "(?i)javascript:|data:", perl = TRUE)
  expect_match(links, "href=\"https://example.org\"", fixed = TRUE)
  expect_match(links, "href=\"#ch-c1\"", fixed = TRUE)
  expect_match(links, "href=\"mailto:x@example.org\"", fixed = TRUE)
  image <- note_html("![plot](https://example.org/p.png)")
  expect_no_match(image, "<img", fixed = TRUE)
  expect_match(image, "<a href=\"https://example.org/p.png\">plot</a>", fixed = TRUE)
})

test_that("text exports keep Markdown but never run or embed what was typed", {
  note <- "**bold** <script>x</script> a < b\n```{r}\nstop()\n```\n`r 1 + 1` {{< include f.qmd >}}"
  for (fmt in c("rmd", "qmd")) {
    out <- note_markdown(note, fmt)
    expect_no_match(out, "[`<]")
    expect_match(out, "**bold**", fixed = TRUE)
  }
  md <- note_markdown(note, "md")
  expect_no_match(md, "<script", fixed = TRUE)
  expect_match(md, "a < b", fixed = TRUE)
})

editable_project <- function() {
  p <- Project(datasets::ToothGrowth, "Teeth", "ToothGrowth")
  p <- project_add_chapter(p, "One")
  cid <- p@chapters[[1]]@id
  p <- project_add_item(p, cid, Item("analysis", "tests", roles = list(x = "len", y = "supp"),
                                     opts = list(test = "t2")))
  project_add_item(p, cid, Item("analysis", "descriptives", roles = list(vars = "len"),
                                opts = list(stats = "mean", digits = 2)))
}
item_ids <- function(p) vapply(p@chapters[[1]]@items, function(i) i@id, "")

test_that("a note can be inserted at the start, between items or at the end", {
  p <- editable_project()
  cid <- p@chapters[[1]]@id
  ids <- item_ids(p)
  note <- Item("note", text = "n")
  expect_equal(item_ids(project_add_item(p, cid, note, after = "0"))[-1], ids)
  expect_equal(item_ids(project_add_item(p, cid, note, after = ids[[1]]))[-2], ids)
  expect_equal(item_ids(project_add_item(p, cid, note))[-3], ids)
  expect_error(project_add_item(p, cid, note, after = "i99"), "No item")
})

test_that("introduction, notes and closing are saved and printed in order", {
  p <- editable_project()
  cid <- p@chapters[[1]]@id
  p <- project_set_text(p, "intro", "Why *this* study.")
  p <- project_set_text(p, "closing", "Next steps:\nrepeat it.")
  p <- project_add_item(p, cid, Item("note", title = "Between", text = "middle text"),
                        after = item_ids(p)[[1]])

  f <- tempfile(fileext = ".ssproj")
  on.exit(unlink(f))
  save_project(p, f)
  q <- load_project(f)
  expect_equal(c(q@intro, q@closing), c(p@intro, p@closing))
  expect_equal(q@chapters[[1]]@items[[2]]@title, "Between")

  html <- build_report(p)
  at <- vapply(c("<h2>Introduction</h2>", "1. One", "<h3>Hypothesis tests</h3>", "<h3>Between</h3>",
                 "<h3>Descriptive statistics</h3>", "<h2>Closing remarks</h2>",
                 "<h2>Methods and reproducibility</h2>"),
               function(x) regexpr(x, html, fixed = TRUE)[[1]], numeric(1))
  expect_true(all(at > 0) && !is.unsorted(at))
  expect_match(html, "Why <em>this</em> study.", fixed = TRUE)

  md <- build_markdown(p, tempfile(), "md")
  expect_match(md, "## Introduction", fixed = TRUE)
  expect_match(md, "### Between", fixed = TRUE)
  expect_match(md, "## Closing remarks", fixed = TRUE)

  script <- build_script(p)
  expect_match(script, "# Introduction: Why *this* study.", fixed = TRUE)
  expect_match(script, "# Closing remarks: Next steps:\n# repeat it.", fixed = TRUE)
  expect_match(script, "# Note (Between): middle text", fixed = TRUE)
  expect_silent(parse(text = script))
})

test_that("an older project file loads with an empty introduction and closing", {
  f <- tempfile()
  on.exit(unlink(f))
  save_project(editable_project(), f, compress = FALSE)
  txt <- paste(readLines(f, warn = FALSE), collapse = "\n")
  txt <- sub('"schema_version":3', '"schema_version":2', txt, fixed = TRUE)
  txt <- sub('"intro":\\[""\\],"closing":\\[""\\],', "", txt)
  expect_no_match(txt, "intro", fixed = TRUE)
  writeLines(txt, f)
  p <- load_project(f)
  expect_equal(c(p@intro, p@closing), c("", ""))
  expect_equal(p@schema_version, .project_schema_version)
})

test_that("titles typed by the user are not run when an Rmd or qmd is knitted", {
  p <- project_set_text(editable_project(), "name", "x `r stop()`")
  p <- project_set_chapter(p, p@chapters[[1]]@id, title = "y `r stop()`")
  expect_no_match(build_markdown(p, tempfile(), "rmd"), "`r stop", fixed = TRUE)
})

test_that("the preview offers edit controls on the user's text only", {
  p <- editable_project()
  blocks <- report_blocks(p)
  expect_equal(vapply(blocks, function(b) b$kind, ""),
               c("title", "intro", "chapter", "analysis", "analysis", "closing", "appendix"))
  html <- as.character(report_preview(blocks, p, NULL, shiny::NS("r")))
  expect_match(html, "edit|intro", fixed = TRUE)
  expect_match(html, "Generated by R, locked", fixed = TRUE)
  # no control removes an analysis or touches the appendix
  expect_no_match(html, "remove|item", fixed = TRUE)
  expect_null(report_tools(blocks[[7]], p, shiny::NS("r")))
})

test_that("preview module: add, edit, move and remove text; results stay as computed", {
  state <- studio_state()
  state$set_project(editable_project(), view = "report")
  now <- function() shiny::isolate(state$rv$project)
  cid <- now()@chapters[[1]]@id
  ids <- item_ids(now())
  tables <- function(iid) resolve_item(now(), cid, iid)$result@tables
  before <- tables(ids[[1]])

  shiny::testServer(mod_report_server, args = list(state = state), {
    html <- function() paste(output$paper$html, collapse = "")
    session$setInputs(act = "edit|intro")
    expect_match(html(), "ed_text", fixed = TRUE)
    expect_no_match(html(), "rtools", fixed = TRUE)   # one editor, no other controls
    session$setInputs(ed_text = "  Hello **all**  ", save = 1)
    expect_equal(now()@intro, "Hello **all**")
    expect_match(html(), "<strong>all</strong>", fixed = TRUE)

    session$setInputs(act = paste("add|note", cid, ids[[1]], sep = "|"))
    session$setInputs(ed_title = "My reading", ed_text = "", save = 2)
    expect_length(now()@chapters[[1]]@items, 2L)      # an empty note is refused
    session$setInputs(ed_text = "Looks higher", save = 3)
    expect_equal(item_ids(now())[-2], ids)
    note <- item_ids(now())[[2]]

    session$setInputs(act = paste("up|item", cid, note, sep = "|"))
    expect_equal(item_ids(now())[[1]], note)

    session$setInputs(act = paste("edit|item", cid, ids[[1]], sep = "|"))
    session$setInputs(ed_title = "Length by supplement", ed_text = "Mine", save = 4)
    item <- project_get_item(now(), cid, ids[[1]])
    expect_equal(c(item@title, item@text), c("Length by supplement", "Mine"))

    session$setInputs(act = "edit|title")
    session$setInputs(ed_title = " ", save = 5)
    expect_equal(now()@name, "Teeth")
    session$setInputs(ed_title = "Tooth study", save = 6)
    expect_equal(now()@name, "Tooth study")

    session$setInputs(act = paste("edit|chapter", cid, sep = "|"))
    session$setInputs(ed_title = "Growth", save = 7)
    expect_equal(now()@chapters[[1]]@title, "Growth")

    session$setInputs(act = "edit|closing")
    session$setInputs(ed_text = "unsaved", cancel = 1)
    expect_equal(now()@closing, "")

    session$setInputs(act = paste("remove|item", cid, note, sep = "|"))
    expect_equal(item_ids(now()), ids)
    session$setInputs(act = "remove|intro")
    expect_equal(now()@intro, "")
    session$setInputs(act = paste("remove|item", cid, "i99", sep = "|"))   # stale: ignored
    session$setInputs(act = "garbage")
    expect_equal(item_ids(now()), ids)
  })
  expect_equal(tables(ids[[1]]), before)
})

test_that("the router needs a project before showing the report preview", {
  shiny::testServer(studio_server, {
    session$setInputs(studio_nav = "report")
    expect_equal(state$rv$view, "landing")
    state$set_data(datasets::iris, "iris")
    session$setInputs(studio_nav = "report")
    expect_equal(state$rv$view, "report")
  })
})

test_that("a linked image becomes one link, not two nested ones", {
  html <- note_html("[![badge](https://x.org/a.png)](https://y.org)")
  expect_match(html, '<a href="https://y.org">badge</a>', fixed = TRUE)
  expect_no_match(html, "a.png", fixed = TRUE)
})

test_that("names from the data cannot run code or add HTML in the text exports", {
  bad <- "`r 1+1` <b>x</b> {{< env HOME >}}"
  df <- datasets::iris
  names(df)[1] <- bad
  p <- project_add_chapter(Project(df, name = "a \\ \"b\"", data_name = bad), "c")
  p <- project_add_item(p, p@chapters[[1]]@id,
                        Item("analysis", "descriptives", roles = list(vars = bad)))
  for (format in c("md", "rmd", "qmd")) {
    out <- build_markdown(p, withr::local_tempdir(), format)
    expect_no_match(out, "<b>", fixed = TRUE)
    if (format == "md") next
    expect_no_match(out, "`", fixed = TRUE)
    expect_no_match(out, "{{<", fixed = TRUE)
    expect_match(out, 'title: "a \\\\ \\"b\\""', fixed = TRUE)
  }
})
