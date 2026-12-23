#!/usr/bin/env bash
# Renders design/social-card/social-card.html to design/social-card.jpg (1200x630, JPEG q92, 4:4:4,
# progressive, stripped). Every font is a file beside the HTML, so any computer draws the same card.
# Needs Node and ImageMagick.
set -euo pipefail
quality=92
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
npx --yes playwright@1.63.0 screenshot --viewport-size="1200,630" \
  "file://$PWD/design/social-card/social-card.html" "$tmp/card.png" >/dev/null
magick "$tmp/card.png" -strip -quality "$quality" -sampling-factor 4:4:4 -interlace Plane design/social-card.jpg
