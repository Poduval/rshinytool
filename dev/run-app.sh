#!/bin/sh
# Install statstudio from this checkout (replacing any installed copy) and
# open STATS Studio in the browser.
#
#   dev/run-app.sh          # any free port
#   dev/run-app.sh 4321     # a fixed port
#
# Stop the app with Ctrl+C.
set -eu

port="${1:-}"
case "$port" in
  *[!0-9]*) echo "Usage: $0 [port]" >&2; exit 1 ;;
esac

cd "$(dirname "$0")/.."

# use the normal user library, not the renv one of this project
export RENV_CONFIG_AUTOLOADER_ENABLED=FALSE
lib=$(Rscript --vanilla -e 'cat(.libPaths()[1])')

echo "Installing statstudio into $lib ..."
R CMD INSTALL --library="$lib" .

echo "Starting STATS Studio (Ctrl+C to stop) ..."
exec Rscript --vanilla -e '
  port <- commandArgs(trailingOnly = TRUE)
  if (length(port)) options(shiny.port = as.integer(port[[1]]))
  options(shiny.launch.browser = TRUE)
  library(statstudio, lib.loc = .libPaths()[1])
  statstudio::app()
' $port
