#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SVG="$ROOT/docs/images/ginkgo-mark.svg"
MAC_ICONSET="$ROOT/flutter/macos/Runner/Assets.xcassets/AppIcon.appiconset"
WIN_ICO="$ROOT/flutter/windows/runner/resources/app_icon.ico"

if [[ ! -f "$SVG" ]]; then
  echo "ERROR: Missing source icon $SVG" >&2
  exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

# macOS Dock icons follow Apple HIG ~80.5% (824x824 inside 1024x1024) squircle
# footprint without a hard perimeter stroke that gets clipped by macOS dark/glass
# icon compositing.
cat > "$TMP_DIR/mac-mark.svg" <<'SVG_EOF'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" fill="none">
  <defs>
    <linearGradient id="ginkgoBg" x1="512" y1="100" x2="512" y2="924" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#f2efe5"/>
      <stop offset="100%" stop-color="#e2dfd0"/>
    </linearGradient>
  </defs>
  <rect x="100" y="100" width="824" height="824" rx="185" fill="url(#ginkgoBg)"/>
  <g transform="translate(100 100) scale(17.166667)">
    <path d="M25 35c-1-4-2-8-2-13m0 5c-5-1-12-4-14-9 1-6 8-10 13-6l2 7 2-7c5-3 12 1 13 7-3 5-10 8-15 8" fill="#3d603d" stroke="#3d603d" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
    <path d="m12 17 11 9m-5-12 6 12m12-9-12 9m6-12-6 12" stroke="#ebe8dd" stroke-width=".85" opacity=".72"/>
  </g>
</svg>
SVG_EOF
rsvg-convert -w 1024 -h 1024 "$TMP_DIR/mac-mark.svg" -o "$TMP_DIR/mac-1024.png"

mkdir -p "$MAC_ICONSET"
resize_mac() {
  local px="$1"
  local name="$2"
  magick "$TMP_DIR/mac-1024.png" -resize "${px}x${px}" "$MAC_ICONSET/$name"
}

resize_mac 16   "AppIcon-16.png"
resize_mac 32   "AppIcon-32.png"
resize_mac 32   "AppIcon-32-1.png"
resize_mac 64   "AppIcon-64.png"
resize_mac 128  "AppIcon-128.png"
resize_mac 256  "AppIcon-256.png"
resize_mac 256  "AppIcon-256-1.png"
resize_mac 512  "AppIcon-512.png"
resize_mac 512  "AppIcon-512-1.png"
cp "$TMP_DIR/mac-1024.png" "$MAC_ICONSET/AppIcon-1024.png"

# Windows taskbar/explorer icons look sharpest with tighter padding (~92% fill)
# across standard multi-resolution ICO frames.
WIN_FRAMES=()
for px in 16 24 32 48 64 128 256; do
  inner=$(( px * 92 / 100 ))
  if (( inner < 14 )); then inner="$px"; fi
  rsvg-convert -w "$inner" -h "$inner" "$SVG" -o "$TMP_DIR/win-inner-${px}.png"
  magick "$TMP_DIR/win-inner-${px}.png" -background none -gravity center -extent "${px}x${px}" "$TMP_DIR/win-${px}.png"
  WIN_FRAMES+=("$TMP_DIR/win-${px}.png")
done

magick "${WIN_FRAMES[@]}" "$WIN_ICO"

echo "Generated macOS AppIcon PNGs in $MAC_ICONSET and Windows ICO at $WIN_ICO"
