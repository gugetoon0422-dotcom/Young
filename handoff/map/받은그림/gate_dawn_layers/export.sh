#!/usr/bin/env bash
# Generated artwork is preserved in raw/. These exports only normalize canvas,
# dimensions, and alpha for layout review; they are not final pixel cleanup.
set -euo pipefail
cd "$(dirname "$0")"
temp_dir=$(mktemp -d)
trap 'rm -rf "$temp_dir"' EXIT

magick raw/sky.png -filter point -resize '1920x1080!' sky.png
for layer in far mid fore; do
  magick "raw/$layer.png" -channel A -threshold 50% +channel \
    -filter point -resize '1920x1080!' "$temp_dir/$layer.png"
  # A mirrored return section closes both seams without painted-over detail.
  magick "$temp_dir/$layer.png" \( +clone -flop \) +append "$layer.png"
done

# The generated source has a perfectly flat solid edge at source y=755.
magick raw/ground.png -crop 1672x186+0+755 +repage \
  -channel A -threshold 50% +channel -filter point -resize '1920x210!' \
  -background none -gravity south -extent 1920x1080 "$temp_dir/ground.png"
magick "$temp_dir/ground.png" \( +clone -flop \) +append ground.png

# The gate's rightmost defensive face is x=288; its feet meet y=870.
magick raw/gate.png -channel A -threshold 50% +channel -trim +repage \
  -filter point -resize x600 "$temp_dir/gate.png"
gate_width=$(magick identify -format '%w' "$temp_dir/gate.png")
gate_offset=$((288 - gate_width))
magick -size 360x1080 xc:none "$temp_dir/gate.png" \
  -geometry "${gate_offset}+270" -composite gate.png

magick raw/platform_sheet.png -crop 1532x64+70+276 +repage \
  -channel A -threshold 50% +channel -filter point -resize '360x24!' \
  "$temp_dir/slab.png"
magick "$temp_dir/slab.png" -crop 60x24+0+0 +repage plat_l.png
magick "$temp_dir/slab.png" -crop 30x24+150+0 +repage \( +clone -flop \) +append plat_m.png
magick "$temp_dir/slab.png" -crop 60x24+300+0 +repage plat_r.png
magick raw/platform_sheet.png -crop 59x245+807+545 +repage \
  -channel A -threshold 50% +channel -filter point -resize '24x30!' \
  \( +clone -flip \) -append post.png
