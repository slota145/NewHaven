#!/usr/bin/env bash
# Screenshots of the menu and the game screen (tools/screenshot.gd) on Linux without a monitor (Xvfb + software Vulkan).
# Usage: tools/screenshot.sh [output folder] [region seed] [part]
# (default: build/screenshots, seed 1234, everything; parts can run side by side: village, farm, light, saves, carry, roads, sea, houses, settlers, rocks, fields, benchmark)
set -euo pipefail
project="$(cd "$(dirname "$0")/.." && pwd)"
out="$(realpath -m "${1:-$project/build/screenshots}")"
mkdir -p "$out"
[[ -f /opt/lavapipe/lvp_icd.json ]] && export VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json
xvfb-run -a -s "-screen 0 1280x720x24" godot --path "$project" --resolution 1280x720 \
    -s res://tools/screenshot.gd -- "$out" "${2:-1234}" ${3:-} 2>&1 | grep -E "saved|ERROR|triangles" || true
