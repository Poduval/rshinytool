# ==== Descriptives plots ====

plot_desc_hist <- function(result, popts) {
  p <- result@payload
  if (!length(p$num_vars)) return(plot_message("Add a numeric variable to see histograms."))
  local_studio_par()
  graphics::par(mfrow = plot_layout(length(p$num_vars)))
  bins <- opt_num(popts, "bins", 15)
  dens <- opt_flag(popts, "density", FALSE)
  for (v in p$num_vars) {
    x <- stats::na.omit(p$data[[v]])
    graphics::hist(x, breaks = bins, freq = !dens, main = v, xlab = v,
                   col = grDevices::adjustcolor(studio_palette(1), 0.85),
                   border = "white")
    if (dens && length(x) > 1L) {
      graphics::lines(stats::density(x), col = studio_palette(4)[4], lwd = 2.5)
    }
  }
}

plot_desc_box <- function(result, popts) {
  p <- result@payload
  if (!length(p$num_vars)) return(plot_message("Add a numeric variable to see boxplots."))
  local_studio_par()
  graphics::par(mfrow = plot_layout(length(p$num_vars)))
  cols <- studio_palette(max(1L, nlevels(p$group_values)))
  for (v in p$num_vars) {
    if (is.null(p$group_values)) {
      graphics::boxplot(p$data[[v]], main = v, ylab = v, col = "#C9DCEC",
                        border = studio_palette(1), medcol = studio_palette(4)[4],
                        outpch = 19, outcol = studio_palette(1))
    } else {
      graphics::boxplot(p$data[[v]] ~ p$group_values, main = v, ylab = v,
                        xlab = p$group, col = grDevices::adjustcolor(cols, 0.4),
                        border = cols, outpch = 19)
    }
  }
}

plot_desc_bar <- function(result, popts) {
  p <- result@payload
  if (!length(p$cat_vars)) return(plot_message("Add a categorical variable to see bar charts."))
  local_studio_par(mar = c(4.4, 4.6, 2.4, 1))
  graphics::par(mfrow = plot_layout(length(p$cat_vars)))
  for (v in p$cat_vars) {
    if (is.null(p$group_values)) {
      graphics::barplot(table(p$data[[v]]), main = v, ylab = "Count",
                        col = studio_palette(1), border = NA)
    } else {
      tab <- table(p$group_values, p$data[[v]])
      graphics::barplot(tab, beside = TRUE, main = v, ylab = "Count",
                        col = studio_palette(nrow(tab)), border = NA,
                        legend.text = rownames(tab),
                        args.legend = list(bty = "n", cex = 0.85))
    }
  }
}

plot_desc_qq <- function(result, popts) {
  p <- result@payload
  if (!length(p$num_vars)) return(plot_message("Add a numeric variable to see Q-Q plots."))
  local_studio_par()
  graphics::par(mfrow = plot_layout(length(p$num_vars)))
  for (v in p$num_vars) {
    x <- stats::na.omit(p$data[[v]])
    stats::qqnorm(x, main = v, pch = 19, col = grDevices::adjustcolor(studio_palette(1), 0.7))
    stats::qqline(x, col = studio_palette(4)[4], lwd = 2)
  }
}
