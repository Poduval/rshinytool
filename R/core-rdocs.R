# ==== R documentation lookup (no Shiny) ====
# Reads the help of an installed package, so the app can show R's own wording
# offline and for the user's R version. Nothing is copied into this package.

.rdocs_cache <- new.env(parent = emptyenv())

.rdoc_sections <- c("\\name", "\\title", "\\description", "\\details", "\\references")

#' Title, description, details and references of one help topic as plain text.
#'
#' @param topic Help topic or alias, e.g. `"t.test"`.
#' @param pkg Package name.
#' @return One string, or `NULL` when the help is not installed.
#' @noRd
r_doc_text <- function(topic, pkg = "stats") {
  key <- paste0(pkg, "::", topic)
  if (exists(key, envir = .rdocs_cache, inherits = FALSE)) {
    return(get(key, envir = .rdocs_cache, inherits = FALSE))
  }
  out <- tryCatch(render_r_doc(topic, pkg), error = function(e) NULL,
                  warning = function(w) NULL)
  assign(key, out, envir = .rdocs_cache)
  out
}

render_r_doc <- function(topic, pkg) {
  db <- tools::Rd_db(pkg)
  tags_of <- function(rd) vapply(rd, function(x) attr(x, "Rd_tag"), character(1))
  has_alias <- function(rd) {
    aliases <- rd[tags_of(rd) == "\\alias"]
    topic %in% vapply(aliases, function(a) trimws(paste(unlist(a), collapse = "")), character(1))
  }
  hit <- Find(has_alias, db)
  if (is.null(hit)) return(NULL)
  sub <- structure(hit[tags_of(hit) %in% .rdoc_sections], class = "Rd")
  f <- tempfile(fileext = ".txt")
  on.exit(unlink(f), add = TRUE)
  tools::Rd2txt(sub, out = f, package = pkg, outputEncoding = "UTF-8",
                options = list(underline_titles = FALSE, width = 72L))
  lines <- readLines(f, warn = FALSE, encoding = "UTF-8")
  # drop the "topic  package:x  R Documentation" banner
  lines <- lines[!grepl("R Documentation\\s*$", lines)]
  trimws(paste(lines, collapse = "\n"))
}
