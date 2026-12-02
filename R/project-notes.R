# ==== Project: the user's Markdown text ====
# Notes, the introduction and the closing remarks are Markdown typed by the
# user. A project file may come from someone else, so this text is never
# trusted: no raw HTML, no scripted links, and nothing that would run as code
# when an exported R Markdown or Quarto file is rendered.

# Stands in for "<" while parsing, so the parser never sees an HTML tag.
.note_lt <- "\ue000"

#' A note as safe HTML.
#'
#' Line breaks are kept. Headings are moved below the report's own (`#` is an
#' `h4`), links may only be web, mail or in-page links, and images become
#' links so that nothing is loaded from outside the report.
#' @return One string of HTML.
#' @noRd
note_html <- function(text) {
  text <- paste(enc2utf8(as.character(text)), collapse = "\n")
  text <- gsub(.note_lt, "", text, fixed = TRUE)
  text <- gsub("<", .note_lt, text, fixed = TRUE)
  html <- commonmark::markdown_html(text, hardbreaks = TRUE, extensions = TRUE)
  Encoding(html) <- "UTF-8"
  # an image that is already a link keeps that link only (links cannot nest)
  html <- gsub("(<a href=[^>]*>)<img src=\"[^\"]*\" alt=\"([^\"]*)\"[^>]*/></a>", "\\1\\2</a>", html)
  html <- gsub("<img src=\"([^\"]*)\" alt=\"([^\"]*)\"[^>]*/>", "<a href=\"\\1\">\\2</a>", html)
  # every href the parser did not get from an allowed scheme is dropped
  html <- gsub("href=\"(?!(?i:https?:|mailto:|#))[^\"]*\"", "href=\"#\"", html, perl = TRUE)
  for (level in 6:1) {
    html <- gsub(sprintf("<(/?)h%d>", level), sprintf("<\\1h%d>", min(level + 3L, 6L)), html)
  }
  html <- gsub(.note_lt, "&lt;", html, fixed = TRUE)
  gsub("%EE%80%80", "%3C", html, fixed = TRUE)
}

#' A note as Markdown for the text exports.
#'
#' The Markdown is kept. Raw HTML is escaped, and for R Markdown and Quarto
#' backticks are written as entities so nothing is run when knitted.
#' @param format `"md"`, `"rmd"` or `"qmd"`.
#' @noRd
note_markdown <- function(text, format = "md") {
  text <- gsub("\r\n|\r", "\n", trimws(text))
  if (format == "md") return(gsub("<(?=[A-Za-z/!?])", "&lt;", text, perl = TRUE))
  text <- gsub("<", "&lt;", text, fixed = TRUE)
  gsub("`", "&#96;", text, fixed = TRUE)
}
