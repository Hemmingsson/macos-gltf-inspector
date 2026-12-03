#!/bin/bash
# Regenerate the three supplied models' thumbnails and short Finder footage.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib/dev-env.sh
frameworks="${GLTF_DEMO_FRAMEWORKS:-$DERIVED_DATA/Build/Products/Debug}"
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
xcrun swiftc -parse-as-library demo-video/finder-models.swift \
  -F "$frameworks" -framework Renderer -framework GLTFCore \
  -Xlinker -rpath -Xlinker "$frameworks" -o "$scratch/finder-models"
for pair in 'keyboard_casio_vl-tone:keyboard' 'a_gucci_hat:hat' 'punsch-roll:punsch-roll'; do
  model="${pair%%:*}"
  asset="${pair##*:}"
  color=eceef0
  if [[ "$asset" == punsch-roll ]]; then color=f5f5f5; fi
  "$scratch/finder-models" "demo-video/models/$model.glb" "demo-video/finder/$asset.png" | \
    ffmpeg -y -hide_banner -loglevel error -framerate 60 -f image2pipe -c:v png -i - \
      -f lavfi -i "color=c=0x$color:s=1040x760:r=60" \
      -filter_complex '[1:v][0:v]overlay=shortest=1:format=auto,format=yuv420p' \
      -c:v libx264 -crf 15 -preset fast -g 1 -bf 0 "demo-video/finder/$asset.mp4"
done
