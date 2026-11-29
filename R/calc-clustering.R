# ==== k-means clustering engine (no Shiny) ====

#' k-means clustering with elbow curve.
#'
#' @param data Data frame.
#' @param vars Numeric variables (2 or more).
#' @param k Number of clusters.
#' @param standardize Scale variables to unit variance first.
#' @param nstart Random starts.
#' @param seed RNG seed (the caller's RNG state is restored).
#' @noRd
calc_clustering <- function(data, vars, k = 3L, standardize = TRUE, nstart = 25L, seed = 123L) {
  if (length(vars) < 2L) stop("Add at least two numeric variables.", call. = FALSE)
  if (any(vapply(data[vars], detect_type, character(1)) != "numeric")) {
    stop("Clustering needs numeric variables only.", call. = FALSE)
  }
  d <- stats::na.omit(data[vars])
  keep <- as.integer(rownames(d))
  n <- nrow(d)
  k <- as.integer(k)
  if (k < 2L || k >= n) stop("k must be at least 2 and below the number of rows.", call. = FALSE)
  x <- as.matrix(d)
  if (standardize) {
    sds <- apply(x, 2, stats::sd)
    if (any(sds == 0)) stop("A selected variable is constant; remove it or switch off standardising.", call. = FALSE)
    x <- scale(x)
  }
  fit <- with_seed(seed, stats::kmeans(x, centers = k, nstart = nstart))
  kmax <- min(10L, n - 1L)
  elbow <- data.frame(k = seq_len(kmax), tot_withinss = vapply(seq_len(kmax), function(kk) {
    with_seed(seed, stats::kmeans(x, centers = kk, nstart = min(nstart, 10L))$tot.withinss)
  }, numeric(1)))

  cl <- fit$cluster
  profile <- do.call(rbind, lapply(seq_len(k), function(i) {
    data.frame(Cluster = i, Size = sum(cl == i), Share = round(100 * sum(cl == i) / n, 1),
               as.data.frame(as.list(round(colMeans(d[cl == i, , drop = FALSE]), 4)), check.names = FALSE),
               check.names = FALSE)
  }))
  names(profile)[2:3] <- c("Size", "Share (%)")
  fitstats <- data.frame(
    Statistic = c("Total sum of squares", "Within-cluster SS", "Between-cluster SS", "Between / total (%)"),
    Value = c(round(fit$totss, 3), round(fit$tot.withinss, 3), round(fit$betweenss, 3),
              round(100 * fit$betweenss / fit$totss, 1)))
  assign <- cbind(Row = keep, d, Cluster = cl, row.names = NULL)

  # 2D coordinates for plotting: raw variables if 2, else first two PCs
  if (length(vars) == 2L) {
    xy <- as.matrix(d); labs <- vars
  } else {
    pca <- stats::prcomp(x)
    xy <- pca$x[, 1:2]
    pv <- 100 * pca$sdev^2 / sum(pca$sdev^2)
    labs <- sprintf("PC%d (%.1f%% of variance)", 1:2, pv[1:2])
  }
  centers <- do.call(rbind, lapply(seq_len(k), function(i) colMeans(xy[cl == i, , drop = FALSE])))
  list(fit = fit, k = k, n = n, vars = vars, profile = profile, fitstats = fitstats,
       assign = assign, elbow = elbow, xy = xy, labs = labs, centers = centers,
       explained = fit$betweenss / fit$totss, standardize = standardize)
}
