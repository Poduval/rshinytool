# ==== Clustering: module spec ====

analysis_clustering <- function() {
  Analysis(
    id = "clustering",
    title = "Clustering (k-means)",
    description = "Group observations into clusters, check the elbow curve and download the cluster assignments.",
    icon = "cluster",
    roles = list(
      RoleSpec("vars", "Variables to cluster", "numeric", multiple = TRUE,
               hint = "Two or more numeric variables")
    ),
    options_ui = function(opt) {
      tagList(
        numericInput(opt("k"), "Number of clusters (k)", 3, min = 2, max = 12, step = 1),
        checkboxInput(opt("standardize"), "Standardise variables first", TRUE),
        numericInput(opt("nstart"), "Random starts", 25, min = 1, max = 200, step = 1),
        numericInput(opt("seed"), "Random seed (reproducible results)", 123, step = 1)
      )
    },
    plot_options_ui = function(popt) {
      tags$p(class = "muted", "With more than two variables the scatter shows the first two principal components.")
    },
    run = run_clustering,
    script = script_clustering,
    info = info_clustering(),
    method_help = method_help_clustering
  )
}

run_clustering <- function(data, roles, opts) {
  res <- calc_clustering(
    data, role_vars(roles, "vars"), k = opt_num(opts, "k", 3),
    standardize = opt_flag(opts, "standardize", TRUE),
    nstart = opt_num(opts, "nstart", 25), seed = opt_num(opts, "seed", 123)
  )
  AnalysisResult(
    tables = list("Cluster profiles (means)" = res$profile, "Model fit" = res$fitstats,
                  "Assignments" = res$assign),
    plots = list("Cluster scatter" = plot_cluster_scatter, "Elbow plot" = plot_cluster_elbow,
                 "Cluster sizes" = plot_cluster_sizes),
    notes = if (res$n < nrow(data)) sprintf("%d row(s) with missing values were left out.", nrow(data) - res$n) else character(),
    methods = methods_clustering(res, opt_num(opts, "nstart", 25), opt_num(opts, "seed", 123)),
    summary = sprintf("%d clusters explain %.1f%% of the total variance (between-cluster / total sum of squares).",
                      res$k, 100 * res$explained),
    payload = list(res = res)
  )
}

methods_clustering <- function(res, nstart, seed) {
  c(sprintf("K-means clustering (Hartigan-Wong algorithm) was applied to %s using %s complete observations, with k = %d clusters%s.",
            methods_and(res$vars), format(res$n, big.mark = ","), res$k,
            if (res$standardize) "; variables were standardised to zero mean and unit variance first" else ""),
    sprintf("The best of %d random starts was kept (random seed %s), so the result is reproducible.",
            as.integer(nstart), fmt_num(seed)),
    sprintf("The share of variance explained was %.1f%% (between-cluster over total sum of squares).",
            100 * res$explained),
    sprintf("An elbow plot of the total within-cluster sum of squares for k = 1 to %d was provided to help judge the number of clusters.",
            nrow(res$elbow)))
}
