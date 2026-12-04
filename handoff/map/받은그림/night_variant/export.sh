#!/usr/bin/env bash
# Image generation performs relighting; export only crops, resizes and places.
set -euo pipefail
cd "$(dirname "$0")"
temp_dir=$(mktemp -d)
trap 'rm -rf "$temp_dir"' EXIT

magick raw/sky.png -filter Lanczos -resize '1920x1080!' sky.png

# Match the approved mountain ridge and meadow heights. These crops also
# exclude almost invisible generated alpha in otherwise empty margins.
magick raw/far.png -crop 2172x290+0+380 +repage \
  -filter Lanczos -resize '3840x510!' \
  -background none -gravity south -extent 3840x1080 far.png

magick raw/mid.png -crop 2172x213+0+456 +repage \
  -filter Lanczos -resize '3840x378!' \
  -background none -gravity south -extent 3840x1080 mid.png

# Keep the whole gate within x0..287, y270..869; enemy contact face stays x288.
magick raw/gate.png -crop 588x1227+0+442 +repage \
  -filter Lanczos -resize '288x600!' "$temp_dir/gate.png"
magick -size 360x1080 xc:none "$temp_dir/gate.png" \
  -geometry +0+270 -composite gate.png

# Identical approved layers preserve the same place and readable battle floor.
for name in woods mist ground fore close; do
  cp "raw/base/$name.png" "$name.png"
done

# Shared chapter-one platform parts, prepared by the root agent.
for name in plat_l plat_m plat_r post; do
  cp "../chapter1_variants/$name.png" "$name.png"
done
