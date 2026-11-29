# ==== Data import ====

# Delimiter candidates offered in the UI and sniffed for "auto".
.delims <- c(comma = ",", semicolon = ";", tab = "\t", pipe = "|")

#' Guess the delimiter of a text file from its first lines.
#' @noRd
sniff_delim <- function(path) {
  lines <- readLines(path, n = 5L, warn = FALSE, encoding = "UTF-8")
  lines <- lines[nzchar(lines)]
  if (!length(lines)) stop("The file is empty.", call. = FALSE)
  counts <- vapply(.delims, function(d) {
    sum(lengths(regmatches(lines, gregexpr(d, lines, fixed = TRUE))))
  }, numeric(1))
  if (max(counts) == 0) "," else unname(.delims[which.max(counts)])
}

#' Read an uploaded delimited text file.
#'
#' @param path File path.
#' @param sep `"auto"` or one of `names(.delims)`.
#' @param header Does the first row hold column names?
#' @param dec Decimal mark.
#' @return A data frame with syntactically valid column names.
#' @noRd
read_upload <- function(path, sep = "auto", header = TRUE, dec = ".") {
  delim <- if (identical(sep, "auto")) sniff_delim(path) else unname(.delims[[sep]])
  if (delim == ";" && identical(dec, ".") && identical(sep, "auto")) {
    # semicolon files usually come from locales using a decimal comma
    first <- readLines(path, n = 3L, warn = FALSE)
    if (any(grepl("[0-9],[0-9]", first))) dec <- ","
  }
  df <- utils::read.table(
    path, sep = delim, header = header, dec = dec, quote = "\"",
    comment.char = "", na.strings = c("", "NA", "N/A", "na", "NaN", "."),
    stringsAsFactors = FALSE, check.names = TRUE, strip.white = TRUE,
    fill = TRUE, encoding = "UTF-8", fileEncoding = "UTF-8-BOM"
  )
  if (nrow(df) == 0L || ncol(df) == 0L) {
    stop("No data rows could be read from the file.", call. = FALSE)
  }
  df
}

#' Built-in sample data sets offered on the landing page.
#' @return Named list of `list(data, description)`.
#' @noRd
sample_datasets <- function() {
  tooth <- datasets::ToothGrowth
  list(
    iris = list(data = datasets::iris,
                description = "Flower measurements, 3 species"),
    mtcars = list(data = {
      m <- datasets::mtcars
      m$cyl <- factor(m$cyl)
      cbind(car = rownames(m), m, row.names = NULL)
    }, description = "Fuel economy of 32 cars"),
    ToothGrowth = list(data = tooth,
                       description = "Tooth growth by supplement and dose"),
    PlantGrowth = list(data = datasets::PlantGrowth,
                       description = "Plant weight under 3 conditions")
  )
}
