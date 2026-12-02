# ==== Project: Markdown / R Markdown / Quarto export ====
# The same content as the HTML report (chapters, subsets, conclusions, tables,
# figures, methods appendix) as a text document. Results are written as static
# Markdown tables and figures/*.png images, so the document renders without
# the data; the code to recompute them is the "View R code" script.
# Delivered as a .zip: <name>.<md|Rmd|qmd> plus figures/.

md_formats <- c(md = "md", rmd = "Rmd", qmd = "qmd")

md_esc <- function(x) gsub("\\|", "\\\\|", gsub("[\r\n]+", " ", as.character(x)))

# The user's own text as a block quote (see note_markdown() for what is
# neutralised).
md_quote <- function(text, format = "md") {
  paste0("> ", gsub("\n", "\n> ", note_markdown(text, format)))
}

# A title or heading typed by the user, on one line.
md_heading <- function(text, format = "md") md_esc(note_markdown(text, format))

# Introduction or closing remarks; nothing when empty.
md_section <- function(heading, text, format) {
  if (nzchar(trimws(text))) c(paste("##", heading), "", note_markdown(text, format), "")
}

md_table <- function(df, max_rows = 200L) {
  shown <- utils::head(df, max_rows)
  num <- vapply(shown, is.numeric, logical(1))
  cells <- lapply(shown, function(col) vapply(col, function(v) {
    md_esc(if (is.factor(v)) as.character(v) else fmt_cell(v))
  }, character(1)))
  c(paste0("| ", paste(md_esc(names(shown)), collapse = " | "), " |"),
    paste0("|", paste(ifelse(num, "---:", "---"), collapse = "|"), "|"),
    vapply(seq_len(nrow(shown)), function(i) {
      paste0("| ", paste(vapply(cells, `[`, character(1), i), collapse = " | "), " |")
    }, character(1)),
    if (nrow(df) > max_rows) c("", sprintf("*Showing %d of %d rows.*", max_rows, nrow(df))),
    "")
}

# Names and values from the data or a project file reach the text through
# titles, tables and conclusions, not only through the user's notes, so the
# finished document is made safe as a whole: no raw HTML and, for R Markdown
# and Quarto, no inline code or shortcodes. It has no code of its own to keep.
md_neutralise <- function(text, format) {
  text <- gsub("<(?=[A-Za-z/!?])", "&lt;", text, perl = TRUE)
  if (format == "md") return(text)
  text <- gsub("{{<", "{{&lt;", text, fixed = TRUE)
  gsub("`", "&#96;", text, fixed = TRUE)
}

md_yaml <- function(project, format, now) {
  title <- gsub("[\r\n]+", " ", project@name)
  # backticks would be run as inline R code when an Rmd/qmd title is knitted
  if (format != "md") title <- gsub("`", "'", title, fixed = TRUE)
  title <- gsub("\\", "\\\\", title, fixed = TRUE)   # before the quotes add their own
  title <- gsub("\"", "\\\\\"", title)
  date <- format(now, "%Y-%m-%d")
  switch(format,
    qmd = c("---", sprintf("title: \"%s\"", title), sprintf("date: \"%s\"", date),
            "format:", "  html:", "    toc: true", "    embed-resources: true", "---", ""),
    rmd = c("---", sprintf("title: \"%s\"", title), sprintf("date: \"%s\"", date),
            "output:", "  html_document:", "    toc: true", "    self_contained: true", "---", ""),
    c(paste("#", md_heading(project@name)), ""))
}

#' Build the Markdown text of a project; figures are written to `fig_dir`
#' and referenced as `figures/<file>`.
#' @param format `"md"`, `"rmd"` or `"qmd"` (only the header differs).
#' @noRd
build_markdown <- function(project, fig_dir, format = "md", cache = NULL, now = Sys.time()) {
  dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)
  base <- project_data(project)
  nfig <- 0L; ntab <- 0L
  out <- c(md_yaml(project, format, now),
           sprintf("Data: %s \u00b7 %s rows \u00d7 %d columns \u00b7 Generated %s",
                   project@data_name, format(nrow(base), big.mark = ","), ncol(base),
                   format(now, "%Y-%m-%d %H:%M")), "")
  if (!length(project@chapters)) out <- c(out, "This project has no chapters yet.", "")
  out <- c(out, md_section("Introduction", project@intro, format))
  methods <- character()
  for (i in seq_along(project@chapters)) {
    ch <- project@chapters[[i]]
    cd <- chapter_data(project, ch, base)
    subset_txt <- if (length(cd$problems)) {
      paste("The chapter filter could not be applied:", paste(cd$problems, collapse = " "))
    } else if (length(ch@filter@conditions)) {
      sprintf("Subset: %s (%s of %s rows)", cd$description,
              format(cd$n_kept, big.mark = ","), format(cd$n_total, big.mark = ","))
    } else sprintf("All %s rows", format(cd$n_total, big.mark = ","))
    subset_note <- if (!length(cd$problems) && length(ch@filter@conditions)) {
      sprintf(" This chapter used the subset %s (%s of %s rows).", cd$description,
              format(cd$n_kept, big.mark = ","), format(cd$n_total, big.mark = ","))
    } else ""
    out <- c(out, sprintf("## %d. %s", i, md_heading(ch@title, format)), "", paste0("*", md_esc(subset_txt), "*"), "")
    if (!length(ch@items)) out <- c(out, "This chapter has no items.", "")
    fam <- list()
    for (j in seq_along(ch@items)) {
      it <- ch@items[[j]]
      if (it@type == "note") {
        out <- c(out, if (nzchar(it@title)) c(paste("###", md_heading(it@title, format)), ""),
                 md_quote(it@text, format), "")
        next
      }
      analysis <- get_analysis(it@analysis_id)
      title <- if (nzchar(it@title)) it@title else if (is.null(analysis)) it@analysis_id else analysis@title
      roles_txt <- if (is.null(analysis)) "" else describe_roles(analysis, it@roles)
      out <- c(out, paste("###", md_heading(title, format)), "",
               if (nzchar(roles_txt)) c(paste0("*", md_esc(roles_txt), "*"), ""))
      res <- resolve_item(project, ch@id, it@id, cache, base = base)
      comment <- if (nzchar(trimws(it@text))) c("**Notes**", "", md_quote(it@text, format), "")
      if (res$status != "ok") {
        out <- c(out, "**This item is not included: it could not be computed.**", "",
                 paste("-", md_esc(res$problems)), "", comment)
        next
      }
      r <- res$result
      fam <- c(fam, list(family_rows(title, j, r)))
      if (length(r@methods)) {
        methods <- c(methods, sprintf("**%s, %s.** %s%s", md_heading(ch@title, format), md_heading(title, format),
                                      paste(r@methods, collapse = " "), subset_note))
      }
      out <- c(out, paste0("**", gsub("\n", " ", r@summary), "**"), "",
               if (length(r@notes)) c(paste("> ", r@notes), ""))
      for (k in seq_along(r@tables)) {
        ntab <- ntab + 1L
        out <- c(out, sprintf("**Table %d.** %s", ntab, md_esc(names(r@tables)[k])), "",
                 md_table(r@tables[[k]]))
      }
      for (k in seq_along(r@plots)) {
        nfig <- nfig + 1L
        fname <- sprintf("figure-%02d.png", nfig)
        report_plot_png(r@plots[[k]], r, it@popts, file.path(fig_dir, fname))
        out <- c(out, sprintf("![Figure %d. %s](figures/%s)", nfig, md_esc(names(r@plots)[k]), fname),
                 "", sprintf("*Figure %d.* %s", nfig, md_esc(names(r@plots)[k])), "")
      }
      out <- c(out, comment)
    }
    rows <- fam[!vapply(fam, is.null, logical(1))]
    if (length(rows) && nrow(f <- do.call(rbind, rows)) >= 2L) {
      adj <- family_adjust(f, "holm")
      out <- c(out, "### Multiple testing in this chapter", "", paste0("> ", family_warning(f)), "",
               family_summary(adj, "holm"), "", md_table(family_display(adj), 500L))
    }
  }
  out <- c(out, md_section("Closing remarks", project@closing, format))
  version <- tryCatch(as.character(utils::packageVersion(utils::packageName())), error = function(e) "unknown")
  r_version <- paste(R.version$major, R.version$minor, sep = ".")
  out <- c(out, "## Methods and reproducibility", "",
           if (length(methods)) c("### Statistical methods", "", rbind(methods, "")),
           "### Data", "",
           paste0("- Data set: ", project@data_name),
           sprintf("- Size: %s rows, %d columns", format(nrow(base), big.mark = ","), ncol(base)),
           paste0("- Content fingerprint: ", substr(project@data_hash, 1L, 12L)),
           if (length(project@overrides)) {
             paste0("- Column types set by hand: ",
                    paste(sprintf("%s as %s", names(project@overrides), project@overrides), collapse = "; "))
           }, "",
           if (length(project@steps)) c("### Data preparation", "",
             "These steps were applied to the data before any chapter filter, in this order.", "",
             sprintf("%d. %s", seq_along(project@steps), vapply(project@steps, describe_step, character(1))), ""),
           "### Software", "",
           sprintf("All analyses were run in R version %s (R Core Team, %s) using STATS Studio (R package statstudio %s).",
                   r_version, R.version$year, version), "",
           "### References", "",
           sprintf("R Core Team (%s). R: A language and environment for statistical computing. R Foundation for Statistical Computing, Vienna, Austria. https://www.R-project.org/", R.version$year), "",
           "---", "",
           "*Created with STATS Studio. Tables and figures reflect the project at the time of export. Results are static; use \"View R code\" in the app for a script that recomputes them.*", "")
  md_neutralise(paste0(paste(out, collapse = "\n"), "\n"), format)
}

#' Write `<name>.<ext>` and `figures/` into `dir`; returns the document name.
#' @noRd
write_markdown_files <- function(project, dir, format = c("md", "rmd", "qmd"), cache = NULL) {
  format <- match.arg(format)
  dir.create(dir, showWarnings = FALSE, recursive = TRUE)
  base <- slugify(project@name)
  doc <- paste0(if (nzchar(base)) base else "report", ".", md_formats[[format]])
  txt <- build_markdown(project, file.path(dir, "figures"), format, cache)
  writeLines(enc2utf8(txt), file.path(dir, doc), useBytes = TRUE)
  doc
}

#' Zip `files` (relative to `root`) into `path`.
#' @noRd
zip_files <- function(path, root, files) {
  old <- setwd(root)
  on.exit(setwd(old), add = TRUE)
  status <- utils::zip(zipfile = normalizePath(path, mustWork = FALSE), files = files, flags = "-r9Xq")
  if (!identical(as.integer(status), 0L) || !file.exists(path)) {
    stop("The zip file could not be created (is a zip tool installed?).", call. = FALSE)
  }
  invisible(path)
}

#' Write a zip with `<name>.<ext>` and `figures/` to `path`.
#' @noRd
write_markdown_zip <- function(project, path, format = c("md", "rmd", "qmd"), cache = NULL) {
  format <- match.arg(format)
  dir <- tempfile("md-export-")
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  doc <- write_markdown_files(project, dir, format, cache)
  zip_files(path, dir, c(doc, "figures"))
}
