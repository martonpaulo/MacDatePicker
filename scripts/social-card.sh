#!/usr/bin/env bash
# Renders design/social-card/social-card.html to design/social-card.jpg (1200x630, JPEG q92, 4:4:4,
# progressive, stripped). Every font is a file beside the HTML, so any computer draws the same card.
# Needs Node and ImageMagick.
# When the pinned browser build is missing, the script stops and prints the one command that installs it.
set -euo pipefail
quality=92
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
if ! npx --yes playwright@1.63.0 screenshot --viewport-size="1200,630" \
  "file://$PWD/design/social-card/social-card.html" "$tmp/card.png" >/dev/null 2>"$tmp/err"; then
  cat "$tmp/err" >&2
  if grep -q "Executable doesn't exist" "$tmp/err"; then
    echo "social-card.sh: the pinned browser build is missing. Install it, then run this again:" >&2
    echo "  npx --yes playwright@1.63.0 install --only-shell chromium" >&2
  fi
  exit 1
fi
magick "$tmp/card.png" -strip -quality "$quality" -sampling-factor 4:4:4 -interlace Plane design/social-card.jpg
