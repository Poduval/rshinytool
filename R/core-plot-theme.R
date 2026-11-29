# ==== Plot theme (base graphics) ====

#' Palette used across all plots; first colour is the accent.
#' @noRd
studio_palette <- function(n = 8L) {
  base <- c("#4F46E5", "#0EA5A4", "#F59E0B", "#EF4444", "#8B5CF6",
            "#10B981", "#EC4899", "#64748B")
  rep_len(base, n)
}

#' Apply the studio graphical parameters until the calling function exits.
#'
#' Restores `par()` on exit, so plots never leak global state.
#' @param ... Overrides passed to `graphics::par()`.
#' @noRd
local_studio_par <- function(..., .env = parent.frame()) {
  args <- list(mar = c(4.4, 4.6, 2.4, 1), mgp = c(2.6, 0.7, 0), las = 1,
               bty = "l", col.axis = "#475569", col.lab = "#334155",
               col.main = "#0F172A", fg = "#94A3B8", cex.axis = 0.95,
               cex.lab = 1.05, font.main = 2, cex.main = 1.1, tcl = -0.3)
  args <- utils::modifyList(args, list(...))
  old <- do.call(graphics::par, args)
  do.call(on.exit, list(substitute(graphics::par(old), list(old = old)),
                        add = TRUE), envir = .env)
  invisible(old)
}

#' Draw a centred message instead of a plot.
#' @noRd
plot_message <- function(msg) {
  local_studio_par(mar = c(0, 0, 0, 0))
  graphics::plot.new()
  graphics::text(0.5, 0.5, msg, col = "#64748B", cex = 1.2)
}

#' Number of columns/rows for an array of `n` small plots.
#' @noRd
plot_layout <- function(n) {
  cols <- min(3L, n)
  c(ceiling(n / cols), cols)
}
