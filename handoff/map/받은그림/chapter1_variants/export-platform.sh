#!/usr/bin/env bash
# Painted stone with a quiet repeatable middle and finished endcaps.
set -euo pipefail
cd "$(dirname "$0")"
temp_dir=$(mktemp -d)
trap 'rm -rf "$temp_dir"' EXIT
# Fill the fixed24px body all the way down to the support attachment line.
magick raw/platform.png -crop 2120x94+26+313 +repage \
  -filter Lanczos -resize '480x24!' "$temp_dir/slab.png"
magick "$temp_dir/slab.png" -crop 60x24+0+0 +repage plat_l.png
magick "$temp_dir/slab.png" -crop 60x24+210+0 +repage plat_m.png
magick "$temp_dir/slab.png" -crop 60x24+420+0 +repage plat_r.png
cp ../gate_dawn_depth/post.png post.png
