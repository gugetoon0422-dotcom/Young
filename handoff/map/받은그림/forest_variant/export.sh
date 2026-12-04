#!/usr/bin/env bash
# Preserve generated originals; export by cropping, resizing and placement only.
set -euo pipefail
cd "$(dirname "$0")"
base_dir="../gate_dawn_depth"
temp_dir=$(mktemp -d)
trap 'rm -rf "$temp_dir"' EXIT

# Shared dawn geography, floor and gate stay identical.
for name in sky far mist ground gate fore; do
  cp "$base_dir/$name.png" "$name.png"
done
# Use the new shared Chapter 1 platform parts supplied by the root task.
for name in plat_l plat_m plat_r post; do
  cp "../chapter1_variants/$name.png" "$name.png"
done
cp "$base_dir/map.json" map.json

# Crop empty margins with only almost invisible alpha noise. Preserve the
# artwork's aspect ratio: 2172 -> 3840 scales both axes by about 1.768.
magick raw/woods.png -crop 2172x232+0+492 +repage \
  -filter Lanczos -resize 3840x \
  -background none -gravity south -extent 3840x1080 woods.png

magick raw/mid.png -crop 2172x215+0+460 +repage \
  -filter Lanczos -resize 3840x \
  -background none -gravity south -extent 3840x1080 mid.png

# Each fern clump retains its aspect ratio and softly blurred alpha edges.
# y<900 and x<1200 remain exactly empty on the final close layer.
magick raw/close.png -crop 580x254+660+470 +repage \
  -filter Lanczos -resize x180 "$temp_dir/close1.png"
magick raw/close.png -crop 370x124+60+600 +repage \
  -filter Lanczos -resize x120 "$temp_dir/close2.png"
magick raw/close.png -crop 730x184+1400+540 +repage \
  -filter Lanczos -resize x160 "$temp_dir/close3.png"
magick -size 3840x1080 xc:none \
  "$temp_dir/close1.png" -geometry +1320+900 -composite \
  "$temp_dir/close2.png" -geometry +2350+960 -composite \
  "$temp_dir/close3.png" -geometry +3100+920 -composite close.png
