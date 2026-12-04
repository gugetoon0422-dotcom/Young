#!/usr/bin/env bash
# Regenerate aligned PNG layers from preserved image-generation originals.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p layers
for name in 01_garden 02_architecture 03_window_roses 04_foreground_roses 05_sunlight; do
  magick "raw/${name}.png" -filter Lanczos -resize '2880x1620!' "layers/${name}.png"
done
