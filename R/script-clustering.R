# ==== Clustering: R script ====
# Mirrors calc_clustering(). The seed is set before every kmeans() call, as in the app.

script_clustering <- function(df, name, id, roles, opts) {
  vars <- role_vars(roles, "vars")
  k <- as.integer(opt_num(opts, "k", 3))
  nstart <- opt_num(opts, "nstart", 25)
  seed <- opt_num(opts, "seed", 123)
  standardize <- opt_flag(opts, "standardize", TRUE)
  n <- nrow(stats::na.omit(df[vars]))
  kmax <- min(10L, n - 1L)
  d <- sprintf("%s_data", id)
  x <- sprintf("%s_x", id)
  c(sprintf("%s <- na.omit(%s)", d, script_cols(name, vars)),
    sprintf("%s <- as.matrix(%s)", x, d),
    if (standardize) sprintf("%s <- scale(%s)   # zero mean, unit variance", x, x),
    sprintf("set.seed(%s)", script_num(seed)),
    sprintf("%s <- kmeans(%s, centers = %s, nstart = %s)", id, x, script_dep(k), script_num(nstart)),
    sprintf("print(table(Cluster = %s$cluster))", id),
    sprintf("print(aggregate(%s, list(Cluster = %s$cluster), mean))   # cluster profiles", d, id),
    sprintf("cat(\"Between / total SS:\", round(100 * %s$betweenss / %s$totss, 1), \"%%\\n\")", id, id),
    sprintf("%s_elbow <- sapply(1:%d, function(k) {", id, kmax),
    sprintf("  set.seed(%s)", script_num(seed)),
    sprintf("  kmeans(%s, centers = k, nstart = %s)$tot.withinss", x, script_num(min(nstart, 10))),
    "})",
    "", "# Plots (simplified versions of the figures in the app)",
    sprintf("plot(1:%d, %s_elbow, type = \"b\", xlab = \"k\", ylab = \"Total within-cluster SS\")", kmax, id),
    if (length(vars) == 2L) {
      sprintf("plot(%s, col = %s$cluster, pch = 19)", d, id)
    } else {
      sprintf("plot(prcomp(%s)$x[, 1:2], col = %s$cluster, pch = 19, xlab = \"PC1\", ylab = \"PC2\")", x, id)
    })
}
