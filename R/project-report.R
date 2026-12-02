# ==== Project: report export ====
# One self-contained HTML file (CSS inline, plots embedded as PNG) walking the
# project in order: chapters, their row subset, then each item's conclusion,
# tables and figures, ending with a methods and reproducibility appendix.
# Items are resolved like in the app (resolve_item()), so a report always shows
# what the project currently computes. No raw data rows are included.

.report_css <- "
:root { --text:#0b1f33; --muted:#64748b; --line:#d5e4f1; --soft:#eaf2f9; --accent:#2a5c85; }
* { box-sizing: border-box; }
body { margin: 0; background: #fff; color: var(--text); font: 15px/1.55 -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; }
main { max-width: 860px; margin: 0 auto; padding: 40px 24px 80px; }
h1 { font-size: 2rem; margin: 0 0 4px; letter-spacing: -.02em; }
h2 { font-size: 1.45rem; margin: 2.2em 0 .3em; padding-bottom: .25em; border-bottom: 2px solid var(--line); }
h3 { font-size: 1.15rem; margin: 1.8em 0 .2em; }
.meta { color: var(--muted); margin: 0 0 1.2em; }
.toc { background: var(--soft); border-radius: 10px; padding: 12px 18px 12px 36px; }
.toc a { color: var(--accent); text-decoration: none; }
.subset { color: var(--muted); font-size: .92rem; margin: 0 0 .8em; }
.vars { color: var(--muted); font-size: .88rem; margin: 0 0 .6em; }
.conclusion { background: #e4eff8; border-left: 4px solid var(--accent); padding: 10px 14px; border-radius: 6px; margin: .6em 0; }
.note-line { background: #fef6e4; border-left: 4px solid #b45309; padding: 8px 14px; border-radius: 6px; margin: .5em 0; font-size: .92rem; }
.problem { background: #fdecec; border-left: 4px solid #dc2626; padding: 8px 14px; border-radius: 6px; margin: .8em 0; }
.problem ul { margin: .3em 0 0; padding-left: 1.2em; }
.user-note { background: #fff8e6; border: 1px solid #f3dca0; padding: 10px 14px; border-radius: 6px; margin: 1em 0; white-space: pre-wrap; }
.caption { font-size: .9rem; margin: 1.1em 0 .3em; }
.table-wrap { overflow-x: auto; }
.data-table { border-collapse: collapse; width: 100%; font-size: .88rem; font-variant-numeric: tabular-nums; }
.data-table th { text-align: left; border-top: 2px solid var(--text); border-bottom: 1px solid var(--text); padding: 5px 10px; white-space: nowrap; }
.data-table td { padding: 4px 10px; border-bottom: 1px solid var(--line); white-space: nowrap; }
.data-table tr:last-child td { border-bottom: 2px solid var(--text); }
.data-table .num { text-align: right; }
.table-note { color: var(--muted); font-size: .8rem; }
.spec td { white-space: normal; vertical-align: top; }
figure { margin: 1.2em 0; page-break-inside: avoid; }
figure img { max-width: 100%; height: auto; border: 1px solid var(--line); border-radius: 6px; }
figcaption { font-size: .9rem; margin-top: .3em; }
dl { display: grid; grid-template-columns: max-content 1fr; gap: 2px 18px; }
dt { color: var(--muted); } dd { margin: 0; }
footer { margin-top: 3em; color: var(--muted); font-size: .8rem; border-top: 1px solid var(--line); padding-top: .8em; }
@media print { main { max-width: none; padding: 0; } h2 { page-break-after: avoid; } .toc a { color: inherit; } }
"

# data: URI of one plot drawn to a PNG (a message is drawn if the plot fails).
report_plot_png <- function(fn, res, popts, file) {
  grDevices::png(file, width = 1500, height = 950, res = 200, bg = "white")
  tryCatch(fn(res, popts),
           error = function(e) plot_message(conditionMessage(e)),
           finally = grDevices::dev.off())
  invisible(file)
}

report_plot_uri <- function(fn, res, popts) {
  f <- tempfile(fileext = ".png")
  on.exit(unlink(f), add = TRUE)
  report_plot_png(fn, res, popts, f)
  paste0("data:image/png;base64,",
         gsub("[\r\n]", "", jsonlite::base64_enc(readBin(f, "raw", file.size(f)))))
}

# "Response: len; Factors: supp, dose" from an item's roles.
describe_roles <- function(analysis, roles) {
  parts <- vapply(analysis@roles, function(spec) {
    vars <- as.character(roles[[spec@name]])
    if (length(vars)) paste0(spec@label, ": ", paste(vars, collapse = ", ")) else NA_character_
  }, character(1))
  paste(parts[!is.na(parts)], collapse = "; ")
}

# "conf = 0.95, test = t2" from an item's options (empty values skipped).
describe_opts <- function(opts) {
  txt <- vapply(names(opts), function(nm) {
    v <- opts[[nm]]
    if (is.null(v) || !length(v)) return(NA_character_)
    paste0(nm, " = ", paste(as.character(v), collapse = "/"))
  }, character(1))
  paste(txt[!is.na(txt)], collapse = ", ")
}

report_item <- function(project, chapter, item, base, cache, counts) {
  if (item@type == "note") return(div(class = "user-note", item@text))
  analysis <- get_analysis(item@analysis_id)
  title <- if (nzchar(item@title)) item@title else if (is.null(analysis)) item@analysis_id else analysis@title
  res <- resolve_item(project, chapter@id, item@id, cache, base = base)
  if (res$status == "ok") {
    counts$family <- c(counts$family, list(
      family_rows(title, counts$item_pos, res$result)))
  }
  roles_txt <- if (is.null(analysis)) "" else describe_roles(analysis, item@roles)
  counts$specs <- c(counts$specs, list(data.frame(
    Chapter = chapter@title, Analysis = title, Variables = roles_txt,
    Options = describe_opts(item@opts), stringsAsFactors = FALSE)))
  head <- tagList(h3(title), if (nzchar(roles_txt)) p(class = "vars", roles_txt))
  comment <- if (nzchar(trimws(item@text))) tagList(
    p(class = "caption", strong("Notes")), div(class = "user-note", trimws(item@text)))
  if (res$status != "ok") {
    return(tagList(head, div(class = "problem",
      strong("This item is not included: it could not be computed."),
      tags$ul(lapply(res$problems, tags$li))), comment))
  }
  r <- res$result
  if (length(r@methods)) {
    counts$methods <- c(counts$methods, list(list(
      chapter = chapter@title, analysis = title, text = paste(r@methods, collapse = " "),
      subset = counts$subset)))
  }
  tagList(
    head,
    p(class = "conclusion", r@summary),
    lapply(r@notes, function(n) p(class = "note-line", n)),
    lapply(seq_along(r@tables), function(i) {
      counts$table <- counts$table + 1L
      div(p(class = "caption", strong(sprintf("Table %d.", counts$table)), " ", names(r@tables)[i]),
          results_table(r@tables[[i]], max_rows = 200L))
    }),
    lapply(seq_along(r@plots), function(i) {
      counts$figure <- counts$figure + 1L
      tags$figure(
        tags$img(src = report_plot_uri(r@plots[[i]], r, item@popts), alt = names(r@plots)[i]),
        tags$figcaption(strong(sprintf("Figure %d.", counts$figure)), " ", names(r@plots)[i]))
    }),
    comment)
}

report_chapter <- function(project, chapter, number, base, cache, counts) {
  cd <- chapter_data(project, chapter, base)
  subset_txt <- if (length(cd$problems)) {
    paste("The chapter filter could not be applied:", paste(cd$problems, collapse = " "))
  } else if (length(chapter@filter@conditions)) {
    sprintf("Subset: %s (%s of %s rows)", cd$description,
            format(cd$n_kept, big.mark = ","), format(cd$n_total, big.mark = ","))
  } else {
    sprintf("All %s rows", format(cd$n_total, big.mark = ","))
  }
  counts$subset <- if (!length(cd$problems) && length(chapter@filter@conditions)) {
    sprintf("This chapter used the subset %s (%s of %s rows).", cd$description,
            format(cd$n_kept, big.mark = ","), format(cd$n_total, big.mark = ","))
  } else ""
  counts$family <- list()
  items <- lapply(seq_along(chapter@items), function(i) {
    counts$item_pos <- i
    report_item(project, chapter, chapter@items[[i]], base, cache, counts)
  })
  tagList(
    h2(id = paste0("ch-", chapter@id), sprintf("%d. %s", number, chapter@title)),
    p(class = "subset", subset_txt),
    if (!length(chapter@items)) p(class = "meta", "This chapter has no items."),
    items, report_family(counts$family))
}

# Multiple-testing section of a chapter (Holm across all its p-values).
report_family <- function(rows) {
  rows <- rows[!vapply(rows, is.null, logical(1))]
  if (!length(rows)) return(NULL)
  fam <- do.call(rbind, rows)
  if (nrow(fam) < 2L) return(NULL)
  adj <- family_adjust(fam, "holm")
  tagList(
    h3("Multiple testing in this chapter"),
    p(class = "note-line", family_warning(fam)),
    p(family_summary(adj, "holm")),
    results_table(family_display(adj), max_rows = 500L))
}

#' Build the HTML report of a project.
#'
#' @param project A `Project`.
#' @param cache Optional result cache (see `new_result_cache()`) to reuse
#'   results already computed in the app.
#' @param now Time stamp shown in the report.
#' @return One string: a complete, self-contained HTML document.
#' @noRd
build_report <- function(project, cache = NULL, now = Sys.time()) {
  base <- project_data(project)
  counts <- new.env(parent = emptyenv())
  counts$table <- 0L
  counts$figure <- 0L
  counts$specs <- list()
  counts$methods <- list()
  counts$subset <- ""
  counts$family <- list()
  counts$item_pos <- 0L

  chapters <- lapply(seq_along(project@chapters), function(i) {
    report_chapter(project, project@chapters[[i]], i, base, cache, counts)
  })

  version <- tryCatch(as.character(utils::packageVersion(utils::packageName())),
                      error = function(e) "unknown")
  overrides <- project@overrides
  specs <- if (length(counts$specs)) do.call(rbind, counts$specs)
  r_version <- paste(R.version$major, R.version$minor, sep = ".")
  methods_section <- if (length(counts$methods)) tagList(
    h3("Statistical methods"),
    lapply(counts$methods, function(m) {
      p(strong(sprintf("%s, %s.", m$chapter, m$analysis)), " ", m$text,
        if (nzchar(m$subset)) paste0(" ", m$subset))
    }))
  appendix <- tagList(
    h2("Methods and reproducibility"),
    methods_section,
    h3("Data"),
    tags$dl(
      tags$dt("Data set"), tags$dd(project@data_name),
      tags$dt("Size"), tags$dd(sprintf("%s rows, %d columns", format(nrow(base), big.mark = ","), ncol(base))),
      tags$dt("Content fingerprint"), tags$dd(substr(project@data_hash, 1L, 12L)),
      if (length(overrides)) tagList(
        tags$dt("Column types set by hand"),
        tags$dd(paste(sprintf("%s as %s", names(overrides), overrides), collapse = "; ")))),
    if (length(project@steps)) tagList(
      h3("Data preparation"),
      p("These steps were applied to the data before any chapter filter, in this order."),
      tags$ol(lapply(project@steps, function(s) tags$li(describe_step(s)))),
      lapply(project_prepared(project)$problems, function(m) p(class = "meta", m))),
    h3("Software"),
    p(sprintf("All analyses were run in R version %s (R Core Team, %s) using STATS Studio (R package statstudio %s).",
              r_version, R.version$year, version)),
    tags$dl(tags$dt("R build"), tags$dd(R.version.string)),
    h3("References"),
    p(sprintf("R Core Team (%s). R: A language and environment for statistical computing. R Foundation for Statistical Computing, Vienna, Austria. https://www.R-project.org/",
              R.version$year)),
    if (!is.null(specs)) tagList(h3("Analysis specifications"), results_table(specs, max_rows = 500L, class = "spec")))

  # <head> is assembled by hand: as.character() on a tag drops tags$head()
  head_html <- as.character(tagList(
    tags$meta(charset = "utf-8"),
    tags$meta(name = "viewport", content = "width=device-width, initial-scale=1"),
    tags$title(project@name), tags$style(HTML(.report_css))))
  body <- tags$body(tags$main(
    h1(project@name),
    p(class = "meta", sprintf("Data: %s \u00b7 %s rows \u00d7 %d columns \u00b7 Generated %s",
                              project@data_name, format(nrow(base), big.mark = ","), ncol(base),
                              format(now, "%Y-%m-%d %H:%M"))),
    if (length(project@chapters)) tags$ol(class = "toc",
      lapply(project@chapters, function(ch) tags$li(tags$a(href = paste0("#ch-", ch@id), ch@title)))),
    if (!length(project@chapters)) p("This project has no chapters yet."),
    chapters,
    appendix,
    tags$footer("Created with STATS Studio. Tables and figures reflect the project at the time of export.")))
  paste0("<!doctype html>\n<html lang=\"en\"><head>", head_html, "</head>\n",
         as.character(body), "\n</html>\n")
}

#' Write the report of a project to `path`.
#' @noRd
write_report <- function(project, path, cache = NULL) {
  html <- build_report(project, cache)
  writeLines(enc2utf8(html), path, useBytes = TRUE)
  invisible(path)
}
