# ==== Project: save and load ====
# A project is one `.ssproj` file: JSON (gzip-compressed by default) holding
# the data, the chapters and the item specs. No external zip tool is needed,
# and the structure is plain data, so files survive package upgrades (R
# objects are never serialised). `schema_version` guards future changes.
#
# R values are written as tagged JSON so types survive the round trip:
#   {"t": "chr" | "num" | "int" | "lgl", "v": [...], "names": [...]}
#   {"t": "fct", "v": [...], "levels": [...], "ordered": false}
#   {"t": "list", "names": [...], "v": [...]}   {"t": "null"}
# NA is JSON null; NaN and +/-Inf (not valid JSON) go in a `special` field.

.project_format <- "statstudio-project"
# 2: data preparation `steps`; 3: report `intro` and `closing`. Older files still load.
.project_schema_version <- 3L

# ---- values -------------------------------------------------------------

encode_value <- function(x) {
  if (is.null(x)) return(list(t = "null"))
  if (is.factor(x)) {
    return(list(t = "fct", v = I(as.character(x)), levels = I(levels(x)),
                ordered = is.ordered(x)))
  }
  if (is.list(x) && !is.object(x)) {
    out <- list(t = "list", v = unname(lapply(x, encode_value)))
    if (!is.null(names(x))) out$names <- I(names(x))
    return(out)
  }
  tag <- if (is.object(x)) NA_character_ else switch(typeof(x),
    character = "chr", double = "num", integer = "int", logical = "lgl", NA_character_)
  if (is.na(tag)) {
    stop(sprintf("Values of class \"%s\" cannot be saved in a project yet.",
                 class(x)[[1L]]), call. = FALSE)
  }
  out <- list(t = tag)
  if (tag == "num") {
    bad <- which(is.nan(x) | is.infinite(x))
    if (length(bad)) {
      out$special <- list(i = I(bad), v = I(as.character(x[bad])))
      x[bad] <- NA_real_
    }
  }
  out$v <- I(unname(x))
  if (!is.null(names(x))) out$names <- I(names(x))
  out
}

# JSON array (parsed as a list, nulls kept) -> atomic vector of `type`.
decode_atomic <- function(vals, type) {
  nulls <- vapply(vals, is.null, logical(1))
  out <- rep(NA, length(vals))
  if (any(!nulls)) out[!nulls] <- unlist(vals[!nulls], use.names = FALSE)
  switch(type, chr = as.character(out), num = as.numeric(out),
         int = as.integer(out), lgl = as.logical(out),
         stop("unknown value type \"", type, "\"", call. = FALSE))
}

decode_value <- function(x) {
  if (!is.list(x) || is.null(x$t)) stop("malformed value", call. = FALSE)
  if (x$t == "null") return(NULL)
  if (x$t == "list") {
    out <- lapply(x$v, decode_value)
    if (!is.null(x$names)) names(out) <- as.character(unlist(x$names))
    return(out)
  }
  if (x$t == "fct") {
    return(factor(decode_atomic(x$v, "chr"), levels = as.character(unlist(x$levels)),
                  ordered = isTRUE(x$ordered)))
  }
  out <- decode_atomic(x$v, x$t)
  if (!is.null(x$special)) {
    out[as.integer(unlist(x$special$i))] <- as.numeric(unlist(x$special$v))
  }
  if (!is.null(x$names)) names(out) <- as.character(unlist(x$names))
  out
}

chr_field <- function(x) as.character(unlist(x))

# ---- data ---------------------------------------------------------------

encode_data <- function(df) {
  cols <- lapply(names(df), function(nm) {
    tryCatch(list(name = nm, col = encode_value(df[[nm]])),
             error = function(e) {
               stop(sprintf("Column \"%s\": %s", nm, conditionMessage(e)), call. = FALSE)
             })
  })
  list(nrow = nrow(df), columns = cols)
}

decode_data <- function(x) {
  cols <- lapply(x$columns, function(cl) decode_value(cl$col))
  names(cols) <- vapply(x$columns, function(cl) cl$name, character(1))
  structure(cols, row.names = .set_row_names(as.integer(x$nrow)), class = "data.frame")
}

# ---- project <-> list ---------------------------------------------------

project_to_list <- function(project) {
  item_out <- function(it) {
    list(id = I(it@id), type = I(it@type), analysis_id = I(it@analysis_id),
         title = I(it@title), text = I(it@text), roles = encode_value(it@roles),
         opts = encode_value(it@opts), popts = encode_value(it@popts))
  }
  chapter_out <- function(ch) {
    list(id = I(ch@id), title = I(ch@title),
         filter = list(
           combine = I(ch@filter@combine),
           conditions = lapply(ch@filter@conditions, function(cond) {
             list(column = I(cond@column), op = I(cond@op), value = encode_value(cond@value))
           })),
         items = lapply(ch@items, item_out))
  }
  list(
    format = .project_format,
    schema_version = .project_schema_version,
    saved_by = tryCatch(as.character(utils::packageVersion(utils::packageName())),
                        error = function(e) NA_character_),
    saved_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"),
    name = I(project@name), data_name = I(project@data_name),
    data_hash = I(project@data_hash), counter = project@counter,
    overrides = encode_value(project@overrides),
    steps = lapply(project@steps, function(s) {
      list(type = I(s@type), output = I(s@output), params = encode_value(s@params))
    }),
    intro = I(project@intro), closing = I(project@closing),
    data = encode_data(project@data),
    chapters = lapply(project@chapters, chapter_out)
  )
}

project_from_list <- function(x) {
  items_in <- function(its) lapply(its, function(it) {
    Item(type = chr_field(it$type), analysis_id = chr_field(it$analysis_id),
         title = chr_field(it$title), roles = decode_value(it$roles) %||% list(),
         opts = decode_value(it$opts) %||% list(),
         popts = decode_value(it$popts) %||% list(),
         text = chr_field(it$text), id = chr_field(it$id))
  })
  chapters <- lapply(x$chapters, function(ch) {
    conds <- lapply(ch$filter$conditions, function(cond) {
      FilterCondition(chr_field(cond$column), chr_field(cond$op), decode_value(cond$value))
    })
    Chapter(title = chr_field(ch$title),
            filter = Filter(conds, chr_field(ch$filter$combine)),
            items = items_in(ch$items), id = chr_field(ch$id))
  })
  project <- Project(decode_data(x$data), name = chr_field(x$name),
                     data_name = chr_field(x$data_name),
                     overrides = decode_value(x$overrides) %||% character())
  if (!identical(project@data_hash, chr_field(x$data_hash))) {
    warning("The data in this project no longer matches what was saved ",
            "(for example a column type could not be restored exactly). ",
            "Results may differ from the original.", call. = FALSE)
  }
  project@steps <- lapply(x$steps, function(s) {
    PrepStep(chr_field(s$type), chr_field(s$output), decode_value(s$params) %||% list())
  })
  project@chapters <- chapters
  project@intro <- chr_field(x$intro %||% "")
  project@closing <- chr_field(x$closing %||% "")
  project@counter <- as.integer(x$counter)
  project@schema_version <- .project_schema_version
  project
}

# ---- files --------------------------------------------------------------

#' Save a project to a file.
#'
#' Writes to a temporary file in the same folder first, so a failed save never
#' destroys the previous version.
#' @param compress Gzip the JSON (default); `FALSE` gives readable text.
#' @return The normalised path, invisibly.
#' @noRd
save_project <- function(project, path, compress = TRUE) {
  if (!dir.exists(dirname(path))) {
    stop(sprintf("The folder \"%s\" does not exist.", dirname(path)), call. = FALSE)
  }
  json <- jsonlite::toJSON(project_to_list(project), auto_unbox = TRUE,
                           null = "null", na = "null", digits = NA)
  tmp <- tempfile(pattern = ".ssproj-", tmpdir = dirname(path))
  on.exit(unlink(tmp), add = TRUE)
  con <- if (compress) gzfile(tmp, "wb") else file(tmp, "wb")
  tryCatch(writeBin(charToRaw(enc2utf8(as.character(json))), con),
           finally = close(con))
  if (!file.rename(tmp, path)) {
    if (!file.copy(tmp, path, overwrite = TRUE)) {
      stop(sprintf("Could not write \"%s\".", path), call. = FALSE)
    }
  }
  invisible(normalizePath(path))
}

#' Read a project file (gzip-compressed or plain).
#'
#' Warns when the restored data no longer matches the hash stored at save time.
#' @noRd
load_project <- function(path) {
  if (!file.exists(path)) stop(sprintf("File not found: %s", path), call. = FALSE)
  x <- tryCatch({
    con <- gzfile(path, "rb")
    on.exit(close(con))
    jsonlite::fromJSON(paste(readLines(con, warn = FALSE, encoding = "UTF-8"),
                             collapse = "\n"), simplifyVector = FALSE)
  }, error = function(e) NULL)
  if (!is.list(x) || !identical(x$format, .project_format)) {
    stop("This is not a STATS Studio project file.", call. = FALSE)
  }
  version <- suppressWarnings(as.integer(x$schema_version))
  if (length(version) != 1L || is.na(version)) {
    stop("The project file is damaged (no version).", call. = FALSE)
  }
  if (version > .project_schema_version) {
    stop("This project was saved by a newer version of STATS Studio. Please update the package.",
         call. = FALSE)
  }
  tryCatch(project_from_list(x), error = function(e) {
    stop("The project file is damaged: ", conditionMessage(e), call. = FALSE)
  })
}
