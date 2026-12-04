#!/usr/bin/env bash
# Retain generated artwork and soft alpha. Only crop, resize, and place on canvases.
# Image creation and magenta removal were done with the image generation tool.
set -euo pipefail
cd "$(dirname "$0")"
temp_dir=$(mktemp -d)
trap 'rm -rf "$temp_dir"' EXIT

magick raw/gate_dawn_sky.png -filter Lanczos -resize '1920x1080!' sky.png

# Cropping discards stray near-invisible alpha in unused canvas space.
# All panorama content is unique across its width: no mirror/duplicate append.
magick cutouts/far.png -crop 2172x310+0+414 +repage \
  -filter Lanczos -resize '3840x462!' \
  -background none -gravity south -extent 3840x1080 far.png

magick cutouts/mid_compact.png -crop 2172x204+0+520 +repage \
  -filter Lanczos -resize '3840x378!' \
  -background none -gravity south -extent 3840x1080 mid.png

# Source y589 is the perfectly flat solid top edge, placed at y870.
magick cutouts/ground.png -crop 2172x135+0+589 +repage \
  -filter Lanczos -resize '3900x210!' \
  -background none -gravity south -extent 3900x1080 ground.png

magick cutouts/fore.png -crop 2172x78+0+646 +repage \
  -filter Lanczos -resize '3840x120!' \
  -background none -gravity south -extent 3840x1080 fore.png

# scroll=1.4 shifts source content towards the gate. Keeping source x<1200
# empty protects world x0..800 throughout the whole visible camera range.
magick raw/gate_dawn_close.png -crop 1565x148+495+576 +repage \
  -filter Lanczos -resize '2580x180!' "$temp_dir/close.png"
magick -size 3840x1080 xc:none "$temp_dir/close.png" \
  -geometry +1200+900 -composite close.png

# Stone body max height600, bottom870; rightmost artwork bounded by x288.
magick cutouts/gate.png -crop 804x1574+38+152 +repage \
  -filter Lanczos -resize '288x600!' "$temp_dir/gate.png"
magick -size 360x1080 xc:none "$temp_dir/gate.png" \
  -geometry +0+270 -composite gate.png

# Flat-top slab and repeatable post. No alpha threshold or palette reduction.
magick cutouts/platform.png -crop 1572x78+50+221 +repage \
  -filter Lanczos -resize '480x24!' "$temp_dir/slab.png"
magick "$temp_dir/slab.png" -crop 60x24+0+0 +repage plat_l.png
magick "$temp_dir/slab.png" -crop 60x24+210+0 +repage plat_m.png
magick "$temp_dir/slab.png" -crop 60x24+420+0 +repage plat_r.png
magick cutouts/platform.png -crop 72x180+800+550 +repage \
  -filter Lanczos -resize '24x60!' post.png
