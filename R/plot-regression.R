# ==== Correlation & regression plots ====

plot_cor_pairs <- function(result, popts) {
  r <- result@payload$res
  d <- r$data
  if (ncol(d) > 8L) d <- d[1:8]
  local_studio_par(mar = c(4, 4, 2, 1))
  panel_cor <- function(x, y, ...) {
    usr <- graphics::par("usr"); on.exit(graphics::par(usr = usr))
    graphics::par(usr = c(0, 1, 0, 1))
    v <- suppressWarnings(stats::cor(x, y, use = "complete.obs", method = r$method))
    graphics::text(0.5, 0.5, sprintf("%.2f", v), cex = 0.8 + 1.4 * abs(v),
                   col = if (v >= 0) studio_palette(1) else studio_palette(4)[4])
  }
  graphics::pairs(d, pch = 19, cex = 0.7, gap = 0.4, lower.panel = panel_cor,
                  col = grDevices::adjustcolor(studio_palette(1), 0.5))
}

plot_cor_heat <- function(result, popts) {
  r <- result@payload$res
  m <- r$matrix
  p <- ncol(m)
  pal <- grDevices::colorRampPalette(c("#EF4444", "#FFFFFF", "#4F46E5"))(41)
  local_studio_par(mar = c(1, 1, 2.4, 1))
  op_pad <- max(nchar(colnames(m)))
  graphics::par(mar = c(0.5 + 0.35 * op_pad, 0.5 + 0.35 * op_pad, 2.4, 1))
  graphics::image(seq_len(p), seq_len(p), t(m[p:1, , drop = FALSE]), zlim = c(-1, 1), col = pal,
                  axes = FALSE, xlab = "", ylab = "", main = "Correlation heatmap")
  graphics::axis(1, at = seq_len(p), labels = colnames(m), las = 2, tick = FALSE)
  graphics::axis(2, at = seq_len(p), labels = rev(colnames(m)), las = 1, tick = FALSE)
  g <- expand.grid(i = seq_len(p), j = seq_len(p))
  graphics::text(g$j, p + 1 - g$i, sprintf("%.2f", m[cbind(g$i, g$j)]), cex = 0.9, col = "#0F172A")
}

plot_reg_fit <- function(result, popts) {
  r <- result@payload$res
  local_studio_par()
  d <- r$data
  num_pred <- r$predictors[vapply(d[r$predictors], is.numeric, logical(1))]
  if (length(r$predictors) == 1L && length(num_pred) == 1L) {
    x <- d[[num_pred]]; y <- d[[r$response]]
    grid <- data.frame(seq(min(x), max(x), length.out = 100))
    names(grid) <- num_pred
    pr <- stats::predict(r$fit, newdata = grid, interval = "confidence", level = r$conf_level)
    graphics::plot(x, y, pch = 19, col = grDevices::adjustcolor(studio_palette(1), 0.6),
                   xlab = num_pred, ylab = r$response, main = "Fitted line with confidence band")
    graphics::polygon(c(grid[[1]], rev(grid[[1]])), c(pr[, "lwr"], rev(pr[, "upr"])),
                      col = grDevices::adjustcolor(studio_palette(1), 0.15), border = NA)
    graphics::lines(grid[[1]], pr[, "fit"], lwd = 3, col = studio_palette(4)[4])
  } else {
    graphics::plot(stats::fitted(r$fit), d[[r$response]], pch = 19,
                   col = grDevices::adjustcolor(studio_palette(1), 0.6),
                   xlab = "Fitted values", ylab = paste("Observed", r$response), main = "Observed vs fitted")
    graphics::abline(0, 1, lwd = 2.5, col = studio_palette(4)[4])
  }
}

plot_reg_diag <- function(which, caption) {
  force(which); force(caption)
  function(result, popts) {
    r <- result@payload$res
    local_studio_par()
    tryCatch(
      graphics::plot(r$fit, which = which, caption = list(caption, caption, caption, caption, caption),
                     sub.caption = "", pch = 19, id.n = 0,
                     col = grDevices::adjustcolor(studio_palette(1), 0.6)),
      error = function(e) plot_message("This diagnostic plot is not available for this model.")
    )
  }
}
