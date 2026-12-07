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

# macOS Dock icons follow Apple HIG ~82% visual squircle footprint inside a
# transparent 1024x1024 canvas so the app icon matches neighboring system apps.
rsvg-convert -w 840 -h 840 "$SVG" -o "$TMP_DIR/mac-inner.png"
magick "$TMP_DIR/mac-inner.png" -background none -gravity center -extent 1024x1024 "$TMP_DIR/mac-1024.png"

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
