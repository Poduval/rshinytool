# ==== Visualisation plots (base graphics) ====
# One function per chart type; all read `result@payload$res` (calc_visualisation()).

viz_title <- function(popts, default) opt_chr(popts, "title", default)

# Legend in the right margin, so it never covers the data (callers widen `mar`).
viz_legend <- function(levels, cols, ...) {
  graphics::legend(x = graphics::par("usr")[2], y = graphics::par("usr")[4], legend = levels, col = cols,
                   bty = "n", cex = 0.9, xpd = NA, ...)
}

plot_viz_scatter <- function(result, popts) {
  r <- result@payload$res
  d <- r$d
  local_studio_par(mar = c(4.4, 4.6, 2.4, if (is.null(d$g)) 1 else 6.5))
  cols <- studio_palette(max(1L, nlevels(d$g)))
  pt <- if (is.null(d$g)) cols[1] else cols[as.integer(d$g)]
  graphics::plot(d$x, d$y, pch = 19, col = grDevices::adjustcolor(pt, 0.7), cex = 1.1,
                 xlab = r$xlab, ylab = r$ylab,
                 main = viz_title(popts, sprintf("%s vs %s", r$ylab, r$xlab)))
  if (opt_flag(popts, "trend", FALSE)) {
    if (is.null(d$g)) {
      if (stats::sd(d$x) > 0) graphics::abline(stats::lm(y ~ x, d), col = studio_palette(4)[4], lwd = 2.5)
    } else for (i in seq_len(nlevels(d$g))) {
      s <- d[d$g == levels(d$g)[i], , drop = FALSE]
      if (nrow(s) > 2L && stats::sd(s$x) > 0) graphics::abline(stats::lm(y ~ x, s), col = cols[i], lwd = 2.5)
    }
  }
  if (!is.null(d$g)) viz_legend(levels(d$g), cols, pch = 19, title = r$glab)
}

plot_viz_line <- function(result, popts) {
  r <- result@payload$res
  d <- r$d
  local_studio_par(mar = c(4.4, 4.6, 2.4, if (is.null(d$g)) 1 else 6.5))
  cols <- studio_palette(max(1L, nlevels(d$g)))
  show_pts <- opt_flag(popts, "points", TRUE)
  graphics::plot(d$x, d$y, type = "n", xlab = r$xlab, ylab = r$ylab,
                 main = viz_title(popts, sprintf("%s by %s", r$ylab, r$xlab)))
  draw <- function(s, col) {
    graphics::lines(s$x, s$y, col = col, lwd = 2.2)
    if (show_pts) graphics::points(s$x, s$y, pch = 19, col = col, cex = 0.9)
  }
  if (is.null(d$g)) draw(d, cols[1]) else for (i in seq_len(nlevels(d$g))) {
    draw(d[d$g == levels(d$g)[i], , drop = FALSE], cols[i])
  }
  if (!is.null(d$g)) viz_legend(levels(d$g), cols, lwd = 2.2, title = r$glab)
}

plot_viz_bar <- function(result, popts) {
  r <- result@payload$res
  val <- r$table
  horiz <- opt_flag(popts, "horizontal", FALSE)
  grouped <- length(dim(val)) == 2L
  cols <- studio_palette(if (grouped) ncol(val) else 1L)
  local_studio_par(mar = c(4.4, if (horiz) 7 else 4.6, 2.4, if (grouped) 6.5 else 1))
  m <- if (grouped) t(unclass(val)) else val
  graphics::barplot(m, beside = grouped, horiz = horiz, col = cols, border = NA,
                    names.arg = if (grouped) NULL else names(val),
                    xlab = if (horiz) r$ylab else r$xlab, ylab = if (horiz) r$xlab else r$ylab,
                    main = viz_title(popts, if (r$ylab == "Count") sprintf("Count by %s", r$xlab)
                                     else sprintf("%s by %s", r$ylab, r$xlab)),
                    legend.text = if (grouped) colnames(val) else NULL,
                    args.legend = list(x = "topright", inset = c(-0.2, 0), xpd = NA, bty = "n", cex = 0.9,
                                       title = r$glab))
}

plot_viz_pie <- function(result, popts) {
  r <- result@payload$res
  s <- r$summary
  local_studio_par(mar = c(1, 1, 2.6, 1))
  labs <- if (opt_flag(popts, "pct_labels", TRUE)) sprintf("%s (%s%%)", s$Category, s$Percent) else s$Category
  graphics::pie(s$Value, labels = labs, col = studio_palette(nrow(s)), border = "white",
                main = viz_title(popts, if (r$ylab == "Count") sprintf("Share of rows by %s", r$xlab)
                                 else sprintf("%s by %s", r$ylab, r$xlab)))
}

plot_viz_box <- function(result, popts) {
  r <- result@payload$res
  d <- r$d
  horiz <- opt_flag(popts, "horizontal", FALSE)
  local_studio_par()
  if (is.null(d$x)) {
    graphics::boxplot(d$y, horizontal = horiz, col = "#C9DCEC", border = studio_palette(1),
                      medcol = studio_palette(4)[4], outpch = 19, outcol = studio_palette(1),
                      main = viz_title(popts, r$ylab), xlab = if (horiz) r$ylab else "",
                      ylab = if (horiz) "" else r$ylab)
  } else {
    cols <- studio_palette(nlevels(d$x))
    graphics::boxplot(y ~ x, data = d, horizontal = horiz, col = grDevices::adjustcolor(cols, 0.4),
                      border = cols, outpch = 19, outcol = cols,
                      main = viz_title(popts, sprintf("%s by %s", r$ylab, r$xlab)),
                      xlab = if (horiz) r$ylab else r$xlab, ylab = if (horiz) r$xlab else r$ylab)
  }
}
