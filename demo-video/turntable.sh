#!/bin/bash
# Render the 15s Metal turntable used by demo-video/index.html.
# Usage: ./demo-video/turntable.sh [path-to.glb]
# Meshopt/quantized AET_Showcase.glb is decoded automatically when needed.
# Uses short H.264 keyframe intervals for compact, seekable source footage.
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck disable=SC1091
source scripts/lib/dev-env.sh

model="${1:-}"
if [[ -z "$model" ]]; then
  if [[ -f demo-video/AET_Showcase.glb ]]; then
    model="demo-video/AET_Showcase.glb"
  else
    echo "Pass a .glb path, or place a decoded AET_Showcase.glb in demo-video/" >&2
    exit 1
  fi
fi
model="$(cd "$(dirname "$model")" && pwd)/$(basename "$model")"

frameworks="${GLTF_DEMO_FRAMEWORKS:-}"
if [[ -z "$frameworks" || ! -d "$frameworks/Renderer.framework" ]]; then
  if [[ -d "$DERIVED_DATA/Build/Products/Debug/Renderer.framework" ]]; then
    frameworks="$DERIVED_DATA/Build/Products/Debug"
  elif [[ -d "$LOCAL_APP/Contents/Frameworks/Renderer.framework" ]]; then
    frameworks="$LOCAL_APP/Contents/Frameworks"
  else
    xcode_fw="$(ls -d "$HOME"/Library/Developer/Xcode/DerivedData/GLTFInspector-*/Build/Products/Debug/Renderer.framework 2>/dev/null | head -1 || true)"
    if [[ -n "$xcode_fw" ]]; then
      frameworks="$(dirname "$xcode_fw")"
    fi
  fi
fi
if [[ -z "${frameworks:-}" || ! -d "$frameworks/Renderer.framework" ]]; then
  echo "Renderer.framework not found. Run ./scripts/dev.sh install first, or set GLTF_DEMO_FRAMEWORKS." >&2
  exit 1
fi

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT

prepared="$model"
python3 - "$model" "$scratch/prepared.glb" <<'PY' || true
import json, struct, subprocess, sys
from pathlib import Path
src, dst = map(Path, sys.argv[1:3])
data = src.read_bytes()
length = struct.unpack_from("<I", data, 12)[0]
js = json.loads(data[20 : 20 + length])
need = set(js.get("extensionsRequired") or [])
if need & {"EXT_meshopt_compression", "KHR_mesh_quantization"}:
    subprocess.check_call(["npx", "--yes", "@gltf-transform/cli", "copy", str(src), str(dst.with_suffix(".decoded.glb"))])
    subprocess.check_call(["npx", "--yes", "@gltf-transform/cli", "dequantize", str(dst.with_suffix(".decoded.glb")), str(dst)])
    print(f"decoded {src.name} → {dst.name}", file=sys.stderr)
else:
    sys.exit(2)
PY
if [[ -f "$scratch/prepared.glb" ]]; then
  prepared="$scratch/prepared.glb"
fi

xcrun swiftc -parse-as-library demo-video/turntable.swift \
  -F "$frameworks" -framework Renderer -framework GLTFCore \
  -Xlinker -rpath -Xlinker "$frameworks" \
  -o "$scratch/turntable"

# Retina canvas at 60 fps, with a keyframe every quarter second for seeking.
# Bake the subdued wallpaper blur once, shared by the footage and the toolbar in HTML.
# Video has no alpha, so both must sample the same full-height canvas backdrop.
ffmpeg -y -hide_banner -loglevel error -i demo-video/assets/readme/sonoma.jpg \
  -vf "scale=1488:1440:force_original_aspect_ratio=increase,crop=1488:1440,gblur=sigma=100,format=rgb24,drawbox=color=0xeceef1@0.94:t=fill" \
  -frames:v 1 demo-video/canvas-backdrop.png

"$scratch/turntable" "$prepared" demo-video/model-metrics.json | ffmpeg -hide_banner -loglevel error \
  -framerate 60 -f image2pipe -c:v png -i - \
  -loop 1 -framerate 60 -i demo-video/canvas-backdrop.png \
  -filter_complex "[1:v]crop=1488:1336:0:104,drawbox=color=0x1f1f21:t=fill:enable='gte(t,8)*lt(t,9.5)'[background];[background][0:v]overlay=shortest=1:format=auto,format=yuv420p" \
  -c:v libx264 -crf 18 -preset fast -g 15 -keyint_min 1 -bf 0 -pix_fmt yuv420p -movflags +faststart \
  "$scratch/turntable.mp4"

mv "$scratch/turntable.mp4" demo-video/turntable.mp4
# Keep a local copy of the rendered AET (or other) model next to the turntable.
destination="$ROOT/demo-video/$(basename "$model")"
if [[ "$prepared" != "$destination" ]]; then
  cp -f "$prepared" "$destination"
fi
echo "Wrote demo-video/turntable.mp4 from $(basename "$model")"
