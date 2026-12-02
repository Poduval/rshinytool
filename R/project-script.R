# ==== Project: R script export ====
# A plain R script that reproduces the project's analyses with base R (stats,
# graphics, utils), no dependency on this package. Layout: data and column
# types, then per chapter its row subset and per item the code of that
# analysis. Each analysis writes its own code (`Analysis@script`, files
# script-<name>.R) and assigns its main result to a variable `r<N>`.
#
# Everything user-typed (names, titles, notes, values) is either turned into
# R literals with deparse() or put in comments with line breaks removed, so
# it can never become executable code.

# ---- escaping helpers (also used by script-<name>.R) ----------------------

script_dep <- function(x) paste(deparse(x, width.cutoff = 500L), collapse = "")
script_str <- function(x) script_dep(as.character(x)[[1L]])
script_chr <- function(x) script_dep(as.character(x))
script_num <- function(x) script_dep(as.numeric(x))
script_lgl <- function(x) if (isTRUE(x)) "TRUE" else "FALSE"

# `data[["var"]]` and `data[c("a", "b")]`
script_col <- function(df, var) sprintf("%s[[%s]]", df, script_str(var))
script_cols <- function(df, vars) sprintf("%s[%s]", df, script_chr(vars))

# A name quoted for use inside a formula.
script_bq <- function(x) paste0("`", gsub("([\\\\`])", "\\\\\\1", x), "`")

# Comment lines, wrapped, with line breaks of the text removed.
script_comment <- function(text, prefix = "# ", width = 78L) {
  text <- trimws(gsub("[\r\n]+", " ", as.character(text)))
  if (!nzchar(text)) return(trimws(prefix, "right"))
  strwrap(text, width = width, prefix = prefix)
}

# One-line version of a user string, safe inside a comment.
script_oneline <- function(x) trimws(gsub("[\r\n]+", " ", as.character(x)))

# File name the script reads the data from when it is not embedded.
script_data_file <- function(project) {
  paste0(slugify(project@data_name), ".csv")
}

# The user's note as comments, keeping its lines.
script_note <- function(text, label = "Note") {
  lines <- strsplit(trimws(paste(as.character(text), collapse = "\n")), "\r\n|\r|\n")[[1L]]
  if (!length(lines)) return(NULL)
  lines[[1L]] <- paste0(label, ": ", lines[[1L]])
  unlist(lapply(lines, script_comment), use.names = FALSE)
}

# ---- data and column types -------------------------------------------------

#' Is the data small enough to be embedded in the script (else it is read
#' from a CSV file next to it)?
#' @noRd
script_embeds_data <- function(project, embed_limit = 20000L) {
  nrow(project@data) * ncol(project@data) <= embed_limit
}

#' Lines that create `data` (embedded CSV, or read from a file when large).
#' @noRd
script_data_lines <- function(project, embed_limit = 20000L) {
  df <- project@data
  tmp <- tempfile(fileext = ".csv")
  on.exit(unlink(tmp), add = TRUE)
  utils::write.csv(df, tmp, row.names = FALSE, fileEncoding = "UTF-8")
  csv <- readLines(tmp, encoding = "UTF-8", warn = FALSE)
  if (script_embeds_data(project, embed_limit)) {
    text <- paste(csv, collapse = "\n")
    dashes <- "-"
    while (grepl(paste0(")", dashes, "\""), text, fixed = TRUE)) dashes <- paste0(dashes, "-")
    c("## ---- Data ----------------------------------------------------------------",
      sprintf("# The data set is embedded below (%s rows, %d columns).",
              format(nrow(df), big.mark = ","), ncol(df)),
      sprintf("data <- read.csv(text = r\"%s(%s)%s\",", dashes, text, dashes),
      "                 check.names = FALSE, stringsAsFactors = FALSE)")
  } else {
    c("## ---- Data ----------------------------------------------------------------",
      "# The data set is large, so it is read from a file. Keep that .csv next to this",
      sprintf("# script (it is in the saved project folder; %s rows, %d columns).",
              format(nrow(df), big.mark = ","), ncol(df)),
      sprintf("data <- read.csv(%s, check.names = FALSE, stringsAsFactors = FALSE,",
              script_str(script_data_file(project))),
      "                 fileEncoding = \"UTF-8\")")
  }
}

#' Lines that give `data` the column types used in STATS Studio.
#' @param raw The imported data (as in the project), `typed` after apply_types().
#' @noRd
script_type_lines <- function(raw, typed) {
  out <- character()
  for (nm in names(typed)) {
    x <- typed[[nm]]
    r <- raw[[nm]]
    col <- script_col("data", nm)
    if (is.factor(x)) {
      default <- levels(factor(if (is.factor(r)) as.character(r) else r))
      out <- c(out, if (identical(levels(x), default)) {
        sprintf("%s <- factor(%s)", col, col)
      } else {
        sprintf("%s <- factor(%s, levels = %s)", col, col, script_chr(levels(x)))
      })
    } else if (is.numeric(x) && !is.numeric(r)) {
      out <- c(out, sprintf("%s <- as.numeric(%s)", col, col))
    }
  }
  if (length(out)) c("# Column types as set in STATS Studio", out) else character()
}

# ---- row filters -----------------------------------------------------------

# Logical expression (as code) for one condition; NA never matches.
script_condition <- function(cond, df, data_name) {
  x <- script_col(data_name, cond@column)
  numeric_col <- is.numeric(df[[cond@column]]) && !is.factor(df[[cond@column]])
  v <- cond@value
  val <- function(i = 1L) if (numeric_col) script_num(v[[i]]) else script_str(v[[i]])
  vals <- function() if (numeric_col) script_num(v) else script_chr(v)
  xx <- if (numeric_col) x else sprintf("as.character(%s)", x)
  code <- switch(cond@op,
    "==" = sprintf("(%s == %s) %%in%% TRUE", xx, val()),
    "!=" = sprintf("(%s != %s) %%in%% TRUE", xx, val()),
    "<" = , "<=" = , ">" = , ">=" = sprintf("(%s %s %s) %%in%% TRUE", x, cond@op, script_num(v[[1L]])),
    "in" = sprintf("%s %%in%% %s", xx, vals()),
    "not_in" = sprintf("!(%s %%in%% %s)", xx, vals()),
    "is_na" = sprintf("is.na(%s)", x),
    "not_na" = sprintf("!is.na(%s)", x))
  code
}

#' Lines that create the chapter's data frame `name` from `data`.
#' @noRd
script_filter_lines <- function(filter, df, name) {
  if (!length(filter@conditions)) return(sprintf("%s <- data", name))
  conds <- vapply(filter@conditions, script_condition, character(1), df = df, data_name = "data")
  glue <- if (filter@combine == "and") " &" else " |"
  keep <- paste0("keep <- ", paste0("(", conds, ")", collapse = paste0(glue, "\n        ")))
  c(script_comment(paste("Subset:", describe_filter(filter))),
    keep,
    sprintf("%s <- data[keep, , drop = FALSE]", name),
    sprintf("%s[] <- lapply(%s, function(x) if (is.factor(x)) droplevels(x) else x)", name, name),
    sprintf("rownames(%s) <- NULL", name))
}

# ---- assembling ------------------------------------------------------------

#' Build the R script of a project.
#'
#' @param cache Optional result cache (see `new_result_cache()`).
#' @return One string. Items that cannot be computed, and analyses without a
#'   script generator, appear as comments.
#' @noRd
build_script <- function(project, cache = NULL, now = Sys.time()) {
  base <- project_data(project)
  out <- c(
    script_comment(paste("Analysis script for the STATS Studio project:", project@name), "# "),
    script_comment(sprintf("Data: %s (%s rows x %d columns). Generated %s.", project@data_name,
                           format(nrow(base), big.mark = ","), ncol(base), format(now, "%Y-%m-%d %H:%M")), "# "),
    "#",
    "# Uses base R only (stats, graphics, utils). Statistical results match the app;",
    "# plots are simplified base-graphics versions of the figures in the app.",
    "# Run it top to bottom, or one section at a time.",
    "",
    script_data_lines(project), "",
    script_type_lines(project@data, apply_types(project@data, project@overrides)), "",
    script_prep_lines(project), if (length(project@steps)) "",
    script_note(project@intro, "Introduction"))

  counter <- 0L
  for (i in seq_along(project@chapters)) {
    ch <- project@chapters[[i]]
    name <- sprintf("chapter_%d", i)
    cd <- chapter_data(project, ch, base)
    out <- c(out, "",
             sprintf("## ---- Chapter %d: %s %s", i, script_oneline(ch@title), strrep("-", 4L)),
             if (length(cd$problems) || cd$n_kept == 0L) {
               script_comment(paste("This chapter is skipped:", if (length(cd$problems)) {
                 paste(cd$problems, collapse = " ") } else "its filter leaves no rows."))
             } else script_filter_lines(ch@filter, base, name))
    if (length(cd$problems) || cd$n_kept == 0L) next

    for (j in seq_along(ch@items)) {
      it <- ch@items[[j]]
      if (it@type == "note") {
        out <- c(out, "", script_note(it@text, if (nzchar(it@title)) {
          paste0("Note (", script_oneline(it@title), ")")
        } else "Note"))
        next
      }
      analysis <- get_analysis(it@analysis_id)
      title <- if (nzchar(it@title)) it@title else if (is.null(analysis)) it@analysis_id else analysis@title
      out <- c(out, "", sprintf("# ---- %d.%d %s", i, j, script_oneline(title)),
               script_note(it@text))
      res <- resolve_item(project, ch@id, it@id, cache, base = base)
      if (res$status != "ok") {
        out <- c(out, script_comment(paste("Not included, it could not be computed:",
                                           paste(res$problems, collapse = " "))))
        next
      }
      counter <- counter + 1L
      id <- sprintf("r%d", counter)
      code <- analysis@script(cd$data, name, id, it@roles, it@opts)
      if (is.null(code)) {
        out <- c(out, script_comment("An R script is not available for this analysis yet."))
        next
      }
      out <- c(out,
               if (length(res$result@methods)) {
                 script_comment(paste("Methods:", paste(res$result@methods, collapse = " ")))
               },
               code)
    }
  }
  closing <- script_note(project@closing, "Closing remarks")
  out <- c(out, if (length(closing)) c("", closing), "", "# End of script")
  text <- paste0(paste(out, collapse = "\n"), "\n")
  parsed <- tryCatch(parse(text = text, keep.source = FALSE), error = function(e) e)
  if (inherits(parsed, "error")) {
    stop("The R script could not be generated: ", conditionMessage(parsed), call. = FALSE)
  }
  text
}

#' Write the R script of a project to `path` (UTF-8).
#' @noRd
write_script <- function(project, path, cache = NULL) {
  writeLines(enc2utf8(build_script(project, cache)), path, useBytes = TRUE)
  invisible(path)
}

#' Write the project's data as CSV (what the script reads when not embedded).
#' @noRd
write_data_csv <- function(project, path) {
  utils::write.csv(project@data, path, row.names = FALSE, fileEncoding = "UTF-8")
  invisible(path)
}
