#!/usr/bin/env bash
# Keep generated originals. Export by cropping, resizing, and placing only.
set -euo pipefail
cd "$(dirname "$0")"
temp_dir=$(mktemp -d)
trap 'rm -rf "$temp_dir"' EXIT

# Preserve the approved cinematic gate and the existing playable floor.
for name in sky mid ground gate plat_l plat_m plat_r post; do
  cp "../gate_dawn_cinematic_gate/$name.png" "$name.png"
done

# Exclude almost invisible stray alpha in the empty source margins.
magick raw/far.png -crop 2172x320+0+404 +repage \
  -filter Lanczos -resize '3840x510!' \
  -background none -gravity south -extent 3840x1080 far.png

magick raw/woods.png -crop 2172x232+0+492 +repage \
  -filter Lanczos -resize '3840x390!' \
  -background none -gravity south -extent 3840x1080 woods.png

magick raw/mist.png -crop 2172x334+0+390 +repage \
  -filter Lanczos -resize '3840x180!' "$temp_dir/mist.png"
magick -size 3840x1080 xc:none "$temp_dir/mist.png" \
  -geometry +0+710 -composite mist.png

# Place each distinct plant group separately, without changing its aspect ratio.
magick raw/fore.png -crop 270x160+185+550 +repage -filter Lanczos -resize x80 "$temp_dir/fore1.png"
magick raw/fore.png -crop 480x190+610+520 +repage -filter Lanczos -resize x110 "$temp_dir/fore2.png"
magick raw/fore.png -crop 330x150+1220+560 +repage -filter Lanczos -resize x85 "$temp_dir/fore3.png"
magick raw/fore.png -crop 330x170+1695+540 +repage -filter Lanczos -resize x90 "$temp_dir/fore4.png"
magick -size 3840x1080 xc:none \
  "$temp_dir/fore1.png" -geometry +100+1000 -composite \
  "$temp_dir/fore2.png" -geometry +1100+970 -composite \
  "$temp_dir/fore3.png" -geometry +2210+995 -composite \
  "$temp_dir/fore4.png" -geometry +3340+990 -composite fore.png

# Large defocused flowers stay below900. x<1200 is exactly transparent,
# protecting the gate's world x0..800 even while the camera moves.
magick raw/close.png -crop 550x280+680+444 +repage -filter Lanczos -resize x180 "$temp_dir/close1.png"
magick raw/close.png -crop 420x144+60+580 +repage -filter Lanczos -resize x120 "$temp_dir/close2.png"
magick raw/close.png -crop 730x224+1390+500 +repage -filter Lanczos -resize x165 "$temp_dir/close3.png"
magick -size 3840x1080 xc:none \
  "$temp_dir/close1.png" -geometry +1300+900 -composite \
  "$temp_dir/close2.png" -geometry +2330+960 -composite \
  "$temp_dir/close3.png" -geometry +3100+915 -composite close.png
