#!/usr/bin/env bash
# Reproduce the dusk variant with crop, resize, and placement only.
# Generated originals remain unchanged in raw/.
set -euo pipefail
cd "$(dirname "$0")"
variant_source_dir="../gate_dawn_depth"

# Preserve the approved eight-layer structure, shared scenery, floor, and gate.
for name in woods mist ground gate fore close; do
  cp "$variant_source_dir/$name.png" "$name.png"
done
for name in plat_l plat_m plat_r post; do
  cp "../chapter1_variants/$name.png" "$name.png"
done
cp "$variant_source_dir/map.json" map.json

# Opaque full-frame sky. No color or alpha transforms.
magick raw/sky.png -filter Lanczos -resize '1920x1080!' sky.png

# Crop only the empty margin above the generated mountain band, then place it.
# The main visible peak begins near y574; the upper 570 rows remain transparent.
magick raw/far.png -crop 2172x340+0+384 +repage \
  -filter Lanczos -resize '3840x510!' \
  -background none -gravity south -extent 3840x1080 far.png

# Keep the meadow/tree band, excluding the empty generated margins.
# The unchanged playable floor covers its lower portion starting at y870.
magick raw/mid.png -crop 2172x207+0+458 +repage \
  -filter Lanczos -resize '3840x378!' \
  -background none -gravity south -extent 3840x1080 mid.png
