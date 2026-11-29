# ==== Visualisation engine (no Shiny, no plotting) ====

viz_types <- c(scatter = "Scatter plot", line = "Line plot", bar = "Bar plot",
               pie = "Pie chart", box = "Box plot")

viz_bar_stats <- c(count = "Count of rows", mean = "Mean of Y", median = "Median of Y",
                   sum = "Sum of Y")

#' Prepare the data behind one chart.
#'
#' @param data Data frame (types already applied).
#' @param type One of `names(viz_types)`.
#' @param x,y,group Variable names (`NULL` or `character(0)` when unused).
#' @param stat For bar plots with a Y variable: `count`, `mean`, `median`, `sum`.
#' @return List with `type`, `d` (complete rows, columns `x`, `y`, `g` where
#'   used), `xlab`, `ylab`, `glab`, `summary` (data frame shown as table),
#'   `n`, `dropped` and `notes`.
#' @noRd
calc_visualisation <- function(data, type, x, y = NULL, group = NULL, stat = "count") {
  type <- match.arg(type, names(viz_types))
  x <- if (length(x)) x[[1L]] else NULL
  y <- if (length(y)) y[[1L]] else NULL
  group <- if (length(group)) group[[1L]] else NULL
  if (is.null(x)) stop("Add a variable to \"X variable\".", call. = FALSE)
  kind <- function(v) if (is.null(v)) NA_character_ else detect_type(data[[v]])
  label <- viz_types[[type]]
  notes <- character()
  need <- function(what) stop(sprintf("A %s needs %s.", tolower(label), what), call. = FALSE)

  if (type %in% c("scatter", "line")) {
    if (is.null(y)) need("a numeric X and a numeric Y variable")
    if (kind(x) != "numeric" || kind(y) != "numeric") need("numeric X and Y variables")
    d <- data.frame(x = data[[x]], y = data[[y]])
    if (!is.null(group)) d$g <- droplevels(as.factor(data[[group]]))
    d <- d[stats::complete.cases(d), , drop = FALSE]
    if (nrow(d) < 2L) stop("Fewer than two complete rows are left to plot.", call. = FALSE)
    if (type == "line") d <- d[order(d$x), , drop = FALSE]
    summ <- viz_xy_summary(d)
    out <- list(d = d, xlab = x, ylab = y, summary = summ)
  } else if (type == "box") {
    kx <- kind(x); ky <- kind(y)
    if (is.na(ky)) {
      if (kx != "numeric") need("a numeric variable (and optionally a categorical one)")
      d <- data.frame(y = data[[x]]); vlab <- x; xlab <- ""
    } else if (kx == "numeric" && ky == "categorical") {
      d <- data.frame(x = as.factor(data[[y]]), y = data[[x]]); vlab <- x; xlab <- y
    } else if (kx == "categorical" && ky == "numeric") {
      d <- data.frame(x = as.factor(data[[x]]), y = data[[y]]); vlab <- y; xlab <- x
    } else need("one numeric and (optionally) one categorical variable")
    d <- d[stats::complete.cases(d), , drop = FALSE]
    if (nrow(d) < 2L) stop("Fewer than two complete rows are left to plot.", call. = FALSE)
    if (!is.null(d$x)) d$x <- droplevels(d$x)
    summ <- viz_box_summary(d)
    out <- list(d = d, xlab = xlab, ylab = vlab, summary = summ)
  } else {
    # bar and pie: a categorical X, optionally a numeric Y to aggregate
    if (kind(x) != "categorical") need("a categorical X variable")
    if (!is.null(y) && kind(y) != "numeric") need("a numeric Y variable (or none, to count rows)")
    d <- data.frame(x = as.factor(data[[x]]))
    if (!is.null(y)) d$y <- data[[y]]
    if (!is.null(group) && type == "bar") d$g <- droplevels(as.factor(data[[group]]))
    d <- d[stats::complete.cases(d), , drop = FALSE]
    if (nrow(d) < 1L) stop("No complete rows are left to plot.", call. = FALSE)
    d$x <- droplevels(d$x)
    stat <- if (is.null(y)) "count" else match.arg(stat, names(viz_bar_stats))
    if (type == "pie") {
      stat <- if (is.null(y)) "count" else "sum"
      if (!is.null(y) && any(d$y < 0)) stop("A pie chart cannot show negative values.", call. = FALSE)
    }
    key <- if (is.null(d$g)) list(x = d$x) else list(x = d$x, g = d$g)
    val <- switch(stat,
      count = tapply(rep(1, nrow(d)), key, sum),
      mean = tapply(d$y, key, mean), median = tapply(d$y, key, stats::median),
      sum = tapply(d$y, key, sum))
    val[is.na(val)] <- 0
    summ <- viz_bar_summary(val, is.null(d$g))
    if (type == "pie") {
      if (sum(val) <= 0) stop("All values are zero, so there is nothing to show in a pie chart.", call. = FALSE)
      summ$Percent <- round(100 * summ$Value / sum(summ$Value), 1)
      if (nrow(summ) > 8L) notes <- "A pie chart with more than 8 slices is hard to read; consider a bar plot."
    }
    ylab <- if (stat == "count") "Count" else sprintf("%s of %s", c(mean = "Mean", median = "Median", sum = "Sum")[[stat]], y)
    out <- list(d = d, xlab = x, ylab = ylab, summary = summ, table = val, stat = stat)
    if (!is.null(group) && type == "pie") notes <- c(notes, "\"Colour by\" is not used in a pie chart.")
  }
  if (!is.null(group) && type == "box") notes <- c(notes, "\"Colour by\" is not used in a box plot.")
  if (!is.null(group) && type %in% c("scatter", "line")) out$glab <- group
  if (!is.null(group) && type == "bar") out$glab <- group
  if (!is.null(y) && type == "pie") out$ylab <- sprintf("Sum of %s", y)
  dropped <- nrow(data) - nrow(out$d)
  if (dropped > 0L) notes <- c(sprintf("%d row(s) with missing values were left out of the chart.", dropped), notes)
  c(list(type = type, n = nrow(out$d), dropped = dropped, notes = notes), out)
}

viz_xy_summary <- function(d) {
  one <- function(s) data.frame(N = nrow(s), `Mean X` = mean(s$x), `Mean Y` = mean(s$y),
                                Correlation = if (nrow(s) > 2L && stats::sd(s$x) > 0 && stats::sd(s$y) > 0)
                                  stats::cor(s$x, s$y) else NA_real_,
                                check.names = FALSE)
  if (is.null(d$g)) return(round_df(one(d)))
  rows <- lapply(levels(d$g), function(l) cbind(Group = l, one(d[d$g == l, , drop = FALSE])))
  round_df(do.call(rbind, rows))
}

viz_box_summary <- function(d) {
  five <- function(v) c(N = length(v), Min = min(v), Q1 = unname(stats::quantile(v, 0.25)),
                        Median = stats::median(v), Q3 = unname(stats::quantile(v, 0.75)), Max = max(v))
  if (is.null(d$x)) return(round_df(as.data.frame(as.list(five(d$y)))))
  rows <- lapply(levels(d$x), function(l) {
    v <- d$y[d$x == l]
    cbind(Group = l, as.data.frame(as.list(five(v))))
  })
  round_df(do.call(rbind, rows))
}

viz_bar_summary <- function(val, single) {
  if (single) return(data.frame(Category = names(val), Value = as.numeric(val), stringsAsFactors = FALSE))
  out <- as.data.frame(as.table(val), stringsAsFactors = FALSE)
  names(out) <- c("Category", "Group", "Value")
  out
}
