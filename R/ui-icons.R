# ==== Inline SVG icons (no external assets) ====

.icon_paths <- list(
  upload = '<path d="M12 16V4M12 4l-4 4M12 4l4 4"/><path d="M4 16v3a1 1 0 0 0 1 1h14a1 1 0 0 0 1-1v-3"/>',
  summary = '<path d="M4 6h16M4 12h10M4 18h6"/><circle cx="18" cy="17" r="3"/>',
  flask = '<path d="M9 3h6M10 3v6l-5 9a2 2 0 0 0 1.8 3h10.4a2 2 0 0 0 1.8-3l-5-9V3"/><path d="M7.5 15h9"/>',
  bars = '<path d="M5 20V10M12 20V4M19 20v-7"/>',
  trend = '<path d="M3 17l6-6 4 4 8-8"/><path d="M15 7h6v6"/>',
  cluster = '<circle cx="7" cy="8" r="2.5"/><circle cx="17" cy="9" r="2.5"/><circle cx="12" cy="17" r="2.5"/>',
  chart = '<path d="M4 20V4M4 20h16"/><path d="M8 16l4-5 3 3 4-6"/>',
  table = '<rect x="3" y="4" width="18" height="16" rx="2"/><path d="M3 10h18M9 4v16"/>',
  right = '<path d="M5 12h14M13 6l6 6-6 6"/>',
  left = '<path d="M19 12H5M11 6l-6 6 6 6"/>',
  check = '<path d="M5 12l5 5 9-10"/>',
  x = '<path d="M6 6l12 12M18 6L6 18"/>',
  moon = '<path d="M20 14.5A8 8 0 1 1 9.5 4 6.5 6.5 0 0 0 20 14.5z"/>',
  sun = '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M2 12h2M20 12h2M5 5l1.5 1.5M17.5 17.5L19 19M5 19l1.5-1.5M17.5 6.5L19 5"/>',
  home = '<path d="M4 11l8-7 8 7v8a1 1 0 0 1-1 1h-4v-6H9v6H5a1 1 0 0 1-1-1z"/>',
  database = '<ellipse cx="12" cy="6" rx="8" ry="3"/><path d="M4 6v6c0 1.7 3.6 3 8 3s8-1.3 8-3V6M4 12v6c0 1.7 3.6 3 8 3s8-1.3 8-3v-6"/>',
  search = '<circle cx="11" cy="11" r="6"/><path d="M20 20l-4-4"/>',
  download = '<path d="M12 4v12M12 16l-4-4M12 16l4-4"/><path d="M4 20h16"/>',
  alert = '<path d="M12 4l9 16H3z"/><path d="M12 10v4M12 17v.5"/>',
  info = '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8v.5"/>',
  grid = '<rect x="4" y="4" width="7" height="7" rx="1"/><rect x="13" y="4" width="7" height="7" rx="1"/><rect x="4" y="13" width="7" height="7" rx="1"/><rect x="13" y="13" width="7" height="7" rx="1"/>',
  up = '<path d="M12 19V5M6 11l6-6 6 6"/>',
  down = '<path d="M12 5v14M6 13l6 6 6-6"/>',
  plus = '<path d="M12 5v14M5 12h14"/>',
  trash = '<path d="M4 7h16M10 3h4M6 7l1 13h10l1-13M10 11v6M14 11v6"/>',
  copy = '<rect x="8" y="8" width="12" height="12" rx="2"/><path d="M16 8V6a2 2 0 0 0-2-2H6a2 2 0 0 0-2 2v8a2 2 0 0 0 2 2h2"/>',
  save = '<path d="M5 4h11l3 3v13H5z"/><path d="M8 4v5h7V4M8 20v-6h8v6"/>',
  folder = '<path d="M3 6a1 1 0 0 1 1-1h5l2 2h9a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1z"/>',
  filter = '<path d="M4 5h16l-6 8v6l-4-2v-4z"/>',
  logo = '<rect x="3" y="3" width="18" height="18" rx="5" fill="currentColor" stroke="none"/><path d="M7 15l3-4 3 2 4-6" stroke="#fff"/>'
)

#' Inline SVG icon.
#' @param name Key of `.icon_paths`.
#' @param size Pixel size.
#' @noRd
studio_icon <- function(name, size = 20L) {
  path <- .icon_paths[[name]]
  if (is.null(path)) path <- .icon_paths[["chart"]]
  HTML(sprintf(
    '<svg class="icon icon-%s" width="%d" height="%d" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" focusable="false">%s</svg>',
    name, as.integer(size), as.integer(size), path))
}
