# ==== Hypothesis test plots ====

plot_test_main <- function(result, popts) {
  r <- result@payload$res
  col <- studio_palette(1)
  local_studio_par()
  if (r$kind %in% c("t1", "wilcox1", "shapiro")) {
    x <- stats::na.omit(r$xv)
    graphics::hist(x, breaks = "FD", main = r$x, xlab = r$x,
                   col = grDevices::adjustcolor(col, 0.85), border = "white")
    graphics::abline(v = mean(x), col = studio_palette(4)[4], lwd = 3)
    if (r$kind != "shapiro") graphics::abline(v = r$mu, lty = 2, lwd = 2, col = "#334155")
    graphics::legend("topright", bty = "n", lwd = c(3, if (r$kind != "shapiro") 2),
                     lty = c(1, if (r$kind != "shapiro") 2),
                     col = c(studio_palette(4)[4], if (r$kind != "shapiro") "#334155"),
                     legend = c("Sample mean", if (r$kind != "shapiro") paste("Hypothesised:", r$mu)))
  } else if (r$kind %in% c("tpair", "wilcox_paired")) {
    graphics::hist(r$diff, breaks = "FD", main = paste("Differences:", r$x, "-", r$y),
                   xlab = "Difference", col = grDevices::adjustcolor(col, 0.85), border = "white")
    graphics::abline(v = 0, lty = 2, lwd = 2, col = "#334155")
    graphics::abline(v = mean(r$diff), lwd = 3, col = studio_palette(4)[4])
  } else if (r$kind %in% c("t2", "wilcox", "var")) {
    d <- r$d
    cols <- studio_palette(2)
    graphics::boxplot(v ~ g, data = d, xlab = r$y, ylab = r$x, main = paste(r$x, "by", r$y),
                      col = grDevices::adjustcolor(cols, 0.35), border = cols, outline = FALSE)
    graphics::stripchart(v ~ g, data = d, vertical = TRUE, method = "jitter", pch = 19,
                         col = grDevices::adjustcolor(cols, 0.6), add = TRUE)
    m <- tapply(d$v, d$g, mean)
    graphics::points(seq_along(m), m, pch = 23, bg = "white", cex = 1.8, lwd = 2)
  } else if (r$kind == "chisq") {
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
