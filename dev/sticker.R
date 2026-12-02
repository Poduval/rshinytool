# Regenerates the package sticker: man/figures/logo.png
# Colours match inst/stat-studio/www/css/tokens.css and dark.css.
# Run from the repo root: Rscript --vanilla dev/sticker.R
library(ggplot2)
library(hexSticker)

navy  <- "#0b1f33"  # --text
blue  <- "#2a5c85"  # --accent
sky   <- "#e4eff8"  # --accent-soft
green <- "#2f855a"  # --categorical
lime  <- "#c5f07f"  # --accent in dark.css

set.seed(7)
bars <- data.frame(x = 1:5, y = c(2.2, 3.6, 5.2, 3.9, 2.6))
bars$fill <- ifelse(bars$x == 3, lime, sky)
trend <- data.frame(x = seq(0.6, 5.4, length.out = 80))
trend$y <- 5.9 * exp(-((trend$x - 3)^2) / 2.6)

p <- ggplot() +
  geom_col(data = bars, aes(x, y, fill = fill), width = 0.72) +
  geom_line(data = trend, aes(x, y), colour = green, linewidth = 1.6, lineend = "round") +
  geom_line(data = trend, aes(x, y), colour = lime, linewidth = 0.7, lineend = "round") +
  scale_fill_identity() +
  scale_y_continuous(expand = c(0, 0), limits = c(0, 6.6)) +
  theme_void() +
  theme_transparent()

dir.create("man/figures", showWarnings = FALSE, recursive = TRUE)
sticker(
  p, package = "statstudio",
  p_size = 13, p_y = 1.42, p_color = "#ffffff", p_family = "sans", p_fontface = "bold",
  s_x = 1, s_y = 0.82, s_width = 1.1, s_height = 0.75,
  h_fill = blue, h_color = lime, h_size = 1.2,
  filename = "man/figures/logo.png", dpi = 400
)
