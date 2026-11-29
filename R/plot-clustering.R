# ==== Clustering plots ====

plot_cluster_scatter <- function(result, popts) {
  r <- result@payload$res
  cols <- studio_palette(r$k)
  local_studio_par(mar = c(4.4, 4.6, 2.4, 8))
  graphics::plot(r$xy, col = grDevices::adjustcolor(cols[r$fit$cluster], 0.75), pch = 19, cex = 1.5,
                 xlab = r$labs[1], ylab = r$labs[2],
                 main = sprintf("k-means: %d clusters", r$k))
  graphics::points(r$centers, pch = 4, cex = 3, lwd = 4, col = "#0B1F33")
  usr <- graphics::par("usr")
  graphics::legend(usr[2], usr[4], legend = paste("Cluster", seq_len(r$k)), pch = 19, col = cols,
                   bty = "n", cex = 0.9, xpd = NA)
}

plot_cluster_elbow <- function(result, popts) {
  r <- result@payload$res
  e <- r$elbow
  local_studio_par()
  graphics::plot(e$k, e$tot_withinss, type = "b", pch = 19, lwd = 2.5, cex = 1.4,
                 col = studio_palette(1), xlab = "Number of clusters (k)",
                 ylab = "Total within-cluster sum of squares", main = "Elbow plot", xaxt = "n")
  graphics::axis(1, at = e$k)
  if (r$k %in% e$k) {
    graphics::points(r$k, e$tot_withinss[e$k == r$k], pch = 19, cex = 2.4, col = studio_palette(4)[4])
  }
}

plot_cluster_sizes <- function(result, popts) {
  r <- result@payload$res
  local_studio_par()
  graphics::barplot(r$profile$Size, names.arg = paste("Cluster", r$profile$Cluster),
                    col = studio_palette(r$k), border = NA, ylab = "Observations",
                    main = "Cluster sizes")
}
