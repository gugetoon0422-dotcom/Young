#!/usr/bin/env bash
# Keep the painted geometry and soft alpha; crop/scale/place only.
set -euo pipefail
cd "$(dirname "$0")"
temp_dir=$(mktemp -d)
trap 'rm -rf "$temp_dir"' EXIT

# Uniform 0.4 scale. A small bottom crop gives a level stone foundation.
# The left continuation of the wall extends outside the viewport, as intended.
magick raw/gate_dawn_gate_cinematic.png -crop 1000x1500+0+10 +repage \
  -filter Lanczos -resize 400x600 "$temp_dir/architecture.png"
magick -size 360x1080 xc:none "$temp_dir/architecture.png" \
  -geometry -112+270 -composite gate.png
