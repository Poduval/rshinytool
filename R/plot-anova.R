# ==== ANOVA plots ====

plot_anova_box <- function(result, popts) {
  r <- result@payload$res
  local_studio_par(mar = c(5.4, 4.6, 2.4, 1))
  lv <- nlevels(r$group)
  cols <- studio_palette(lv)
  graphics::boxplot(r$data[[r$response]] ~ r$group, xlab = paste(r$factors, collapse = " / "),
                    ylab = r$response, main = paste(r$response, "by", paste(r$factors, collapse = " and ")),
                    col = grDevices::adjustcolor(cols, 0.35), border = cols, outline = FALSE,
                    las = if (lv > 4) 2 else 1)
  graphics::stripchart(r$data[[r$response]] ~ r$group, vertical = TRUE, method = "jitter",
                       pch = 19, col = grDevices::adjustcolor(cols, 0.6), add = TRUE)
}

plot_anova_means <- function(result, popts) {
  r <- result@payload$res
  y <- r$data[[r$response]]
  g <- r$group
  m <- tapply(y, g, mean)
  n <- tapply(y, g, length)
  se <- tapply(y, g, stats::sd) / sqrt(n)
  half <- stats::qt(1 - r$alpha / 2, pmax(n - 1, 1)) * se
  local_studio_par(mar = c(5.4, 4.6, 2.4, 1))
  lim <- range(c(m - half, m + half), na.rm = TRUE)
  graphics::plot(seq_along(m), m, ylim = lim, xlim = c(0.5, length(m) + 0.5), xaxt = "n",
                 xlab = paste(r$factors, collapse = " / "), ylab = paste("Mean of", r$response),
                 main = sprintf("Means with %g%% confidence intervals", 100 * (1 - r$alpha)),
                 pch = 19, cex = 1.6, col = studio_palette(1))
  graphics::axis(1, at = seq_along(m), labels = names(m), las = if (length(m) > 4) 2 else 1)
  graphics::arrows(seq_along(m), m - half, seq_along(m), m + half, angle = 90, code = 3,
                   length = 0.07, lwd = 2, col = studio_palette(1))
  graphics::lines(seq_along(m), m, col = grDevices::adjustcolor(studio_palette(1), 0.4), lwd = 2)
}

plot_anova_tukey <- function(result, popts) {
  r <- result@payload$res
  tk <- if (!is.null(r$pairwise)) r$pairwise else r$tukey
  if (is.null(tk)) return(plot_message("Post-hoc comparisons were not requested."))
  tk <- tk[tk$Term == tk$Term[1], , drop = FALSE]
  k <- nrow(tk)
  has_ci <- all(c("Lower", "Upper") %in% names(tk))
  local_studio_par(mar = c(4.4, max(8, 0.55 * max(nchar(tk$Comparison))), 2.4, 1))
  sig <- tk$`p adj` < r$alpha
  cols <- ifelse(sig, studio_palette(4)[4], studio_palette(1))
  xr <- if (has_ci) range(c(tk$Lower, tk$Upper, 0)) else range(c(tk$Difference, 0))
  ttl <- if (has_ci) sprintf("Tukey HSD, %g%% family-wise confidence", 100 * (1 - r$alpha))
         else sprintf("%s, %s-adjusted (red: p < %g)", posthoc_title(r), adjust_label(r$adjust), r$alpha)
  graphics::plot(tk$Difference, seq_len(k), xlim = xr, ylim = c(0.5, k + 0.5), yaxt = "n",
                 ylab = "", pch = 19, cex = 1.4, col = cols, xlab = "Difference in means",
                 main = ttl, cex.main = if (has_ci) 1.2 else 0.95)
  if (has_ci) graphics::segments(tk$Lower, seq_len(k), tk$Upper, seq_len(k), lwd = 2.5, col = cols)
  graphics::axis(2, at = seq_len(k), labels = tk$Comparison, las = 1, cex.axis = 0.85)
  graphics::abline(v = 0, lty = 2, col = "#3C5166")
}

plot_anova_resid <- function(result, popts) {
  r <- result@payload$res
  local_studio_par()
  graphics::plot(stats::fitted(r$fit), stats::residuals(r$fit), pch = 19,
                 col = grDevices::adjustcolor(studio_palette(1), 0.6),
                 xlab = "Fitted values", ylab = "Residuals", main = "Residuals vs fitted")
  graphics::abline(h = 0, lty = 2, col = "#3C5166")
}

plot_anova_qq <- function(result, popts) {
  r <- result@payload$res
  local_studio_par()
  stats::qqnorm(stats::residuals(r$fit), main = "Normal Q-Q of residuals", pch = 19,
                col = grDevices::adjustcolor(studio_palette(1), 0.7))
  stats::qqline(stats::residuals(r$fit), col = studio_palette(4)[4], lwd = 2)
}
