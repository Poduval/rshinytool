# ==== Hypothesis test plots ====

plot_test_main <- function(result, popts) {
  r <- result@payload$res
  if (identical(r$kind, "multi")) return(plot_test_multi(r))
  if (identical(r$kind, "multi")) return(plot_test_multi(r))
  col <- studio_palette(1)
  local_studio_par()
  if (r$kind %in% c("t1", "wilcox1", "shapiro")) {
    x <- stats::na.omit(r$xv)
    graphics::hist(x, breaks = "FD", main = r$x, xlab = r$x,
                   col = grDevices::adjustcolor(col, 0.85), border = "white")
    graphics::abline(v = mean(x), col = studio_palette(4)[4], lwd = 3)
    if (r$kind != "shapiro") graphics::abline(v = r$mu, lty = 2, lwd = 2, col = "#3C5166")
    graphics::legend("topright", bty = "n", lwd = c(3, if (r$kind != "shapiro") 2),
                     lty = c(1, if (r$kind != "shapiro") 2),
                     col = c(studio_palette(4)[4], if (r$kind != "shapiro") "#3C5166"),
                     legend = c("Sample mean", if (r$kind != "shapiro") paste("Hypothesised:", r$mu)))
  } else if (r$kind %in% c("tpair", "wilcox_paired")) {
    graphics::hist(r$diff, breaks = "FD", main = paste("Differences:", r$x, "-", r$y),
                   xlab = "Difference", col = grDevices::adjustcolor(col, 0.85), border = "white")
    graphics::abline(v = 0, lty = 2, lwd = 2, col = "#3C5166")
    graphics::abline(v = mean(r$diff), lwd = 3, col = studio_palette(4)[4])
  } else if (r$kind %in% c("t2", "wilcox", "var", "kruskal")) {
    d <- r$d
    cols <- studio_palette(nlevels(d$g))
    graphics::boxplot(v ~ g, data = d, xlab = r$y, ylab = r$x, main = paste(r$x, "by", r$y),
                      col = grDevices::adjustcolor(cols, 0.35), border = cols, outline = FALSE,
                      las = if (nlevels(d$g) > 4) 2 else 1)
    graphics::stripchart(v ~ g, data = d, vertical = TRUE, method = "jitter", pch = 19,
                         col = grDevices::adjustcolor(cols, 0.6), add = TRUE)
    m <- tapply(d$v, d$g, mean)
    graphics::points(seq_along(m), m, pch = 23, bg = "white", cex = 1.8, lwd = 2)
  } else if (r$kind %in% table_tests) {
    tab <- r$tab
    graphics::barplot(t(tab), beside = TRUE, col = studio_palette(ncol(tab)), border = NA,
                      xlab = r$x, ylab = "Count", main = paste(r$x, "by", r$y),
                      legend.text = colnames(tab), args.legend = list(bty = "n", title = r$y))
  }
}

plot_test_qq <- function(result, popts) {
  r <- result@payload$res
  x <- if (!is.null(r$diff)) r$diff else if (!is.null(r$xv)) r$xv else NULL
  if (is.null(x)) return(plot_message("Q-Q plot is not available for this test."))
  x <- stats::na.omit(x)
  local_studio_par()
  stats::qqnorm(x, main = "Normal Q-Q plot", pch = 19,
                col = grDevices::adjustcolor(studio_palette(1), 0.7))
  stats::qqline(x, col = studio_palette(4)[4], lwd = 2)
}

# Raw and adjusted p-values of the same test over several variables (-log10 scale,
# longer = stronger evidence; the dashed line is the significance level).
plot_test_multi <- function(r) {
  k <- length(r$x)
  floor_p <- 1e-300
  raw <- -log10(pmax(r$pvals, floor_p))
  adj <- -log10(pmax(r$adjusted, floor_p))
  local_studio_par(mar = c(4.6, max(6, 0.55 * max(nchar(r$x))), 2.4, 1))
  graphics::plot(NA, xlim = c(0, max(c(raw, adj, -log10(r$alpha)) * 1.08)), ylim = c(0.5, k + 0.5),
                 yaxt = "n", ylab = "", xlab = expression(-log[10](p)),
                 main = sprintf("p-values before and after %s adjustment", adjust_label(r$adjust)))
  graphics::axis(2, at = seq_len(k), labels = r$x, las = 1, cex.axis = 0.85)
  graphics::segments(raw, rev(seq_len(k)), adj, rev(seq_len(k)), col = "#94a3b8", lwd = 2)
  graphics::points(raw, rev(seq_len(k)), pch = 1, cex = 1.4, lwd = 2, col = studio_palette(1))
  graphics::points(adj, rev(seq_len(k)), pch = 19, cex = 1.4,
                   col = ifelse(r$adjusted < r$alpha, studio_palette(4)[4], studio_palette(1)))
  graphics::abline(v = -log10(r$alpha), lty = 2, col = "#3C5166")
  graphics::legend("bottomright", bty = "n", pch = c(1, 19), pt.lwd = 2, col = studio_palette(1),
                   legend = c("Unadjusted", "Adjusted (red: significant)"))
}

# Raw and adjusted p-values of the same test over several variables (-log10 scale,
# further right = stronger evidence; the dashed line is the significance level).
plot_test_multi <- function(r) {
  k <- length(r$x)
  raw <- -log10(pmax(r$pvals, 1e-300))
  adj <- -log10(pmax(r$adjusted, 1e-300))
  yy <- rev(seq_len(k))
  local_studio_par(mar = c(4.6, max(6, 0.55 * max(nchar(r$x))), 2.4, 1))
  graphics::plot(NA, xlim = c(0, max(c(raw, adj, -log10(r$alpha))) * 1.08), ylim = c(0.5, k + 0.5),
                 yaxt = "n", ylab = "", xlab = expression(-log[10](p)),
                 main = sprintf("p-values before and after %s adjustment", adjust_label(r$adjust)))
  graphics::axis(2, at = yy, labels = r$x, las = 1, cex.axis = 0.85)
  graphics::segments(raw, yy, adj, yy, col = "#94a3b8", lwd = 2)
  graphics::points(raw, yy, pch = 1, cex = 1.4, lwd = 2, col = studio_palette(1))
  graphics::points(adj, yy, pch = 19, cex = 1.4,
                   col = ifelse(r$adjusted < r$alpha, studio_palette(4)[4], studio_palette(1)))
  graphics::abline(v = -log10(r$alpha), lty = 2, col = "#3C5166")
  graphics::legend("bottomright", bty = "n", pch = c(1, 19), pt.lwd = 2, col = studio_palette(1),
                   legend = c("Unadjusted", "Adjusted (red: significant)"))
}
