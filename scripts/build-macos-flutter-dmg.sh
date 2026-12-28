#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

source "$ROOT/scripts/rust-toolchain-env.sh"

run_no_proxy() {
  env -u http_proxy -u https_proxy -u HTTP_PROXY -u HTTPS_PROXY -u all_proxy -u ALL_PROXY "$@"
}

VERSION_LINE="$(grep -E '^version:' "$ROOT/flutter/pubspec.yaml" | head -n 1)"
RAW_VERSION="${VERSION_LINE#version:}"
RAW_VERSION="$(printf '%s' "$RAW_VERSION" | tr -d '[:space:]')"
VERSION="${RAW_VERSION%%+*}"
BUILD_NUMBER="${RAW_VERSION#*+}"
if [[ "$BUILD_NUMBER" == "$RAW_VERSION" || -z "$BUILD_NUMBER" ]]; then
  BUILD_NUMBER="1"
fi

echo "Building Ginkgo macOS (Rust + Flutter) $VERSION ($BUILD_NUMBER) using Rust toolchain $RUSTUP_TOOLCHAIN"

# Ensure dependencies are resolved via SwiftPM without CocoaPods
(
  cd "$ROOT/flutter"
  flutter pub get --offline || run_no_proxy flutter pub get
)

if [[ -f "$ROOT/flutter/macos/Podfile" ]]; then
  echo "ERROR: flutter/macos/Podfile was created unexpectedly; expected Swift Package Manager only." >&2
  exit 1
fi

APP="$ROOT/flutter/build/macos/Build/Products/Release/Ginkgo.app"
rm -rf \
  "$APP/Contents/Frameworks/ginkgo_flutter_bridge.framework" \
  "$APP/Contents/Resources/AppIcon.icns" \
  "$APP/Contents/Resources/Assets.car"

(
  cd "$ROOT/flutter"
  flutter build macos --release --no-pub --target lib/main.dart --dart-define="GINKGO_RELEASE_VERSION=$VERSION"
)

if [[ ! -d "$APP" ]]; then
  echo "ERROR: Built app not found at $APP" >&2
  exit 1
fi

BIN="$APP/Contents/MacOS/Ginkgo"
APP_ARCHS="$(lipo -archs "$BIN")"
echo "Flutter macOS binary architectures: $APP_ARCHS"

HAS_ARM64=0
HAS_X86_64=0
for a in $APP_ARCHS; do
  [[ "$a" == "arm64" ]] && HAS_ARM64=1
  [[ "$a" == "x86_64" ]] && HAS_X86_64=1
done

INSTALLED_RUST_TARGETS="$(rustup target list --toolchain "$RUSTUP_TOOLCHAIN" --installed)"
if [[ "$HAS_X86_64" -eq 1 ]] && ! printf '%s\n' "$INSTALLED_RUST_TARGETS" | grep -qx 'x86_64-apple-darwin'; then
  echo "Attempting to install x86_64-apple-darwin for Rust $RUSTUP_TOOLCHAIN..."
  rustup target add --toolchain "$RUSTUP_TOOLCHAIN" x86_64-apple-darwin || \
    run_no_proxy rustup target add --toolchain "$RUSTUP_TOOLCHAIN" x86_64-apple-darwin || true
  INSTALLED_RUST_TARGETS="$(rustup target list --toolchain "$RUSTUP_TOOLCHAIN" --installed)"
fi

TARGET_DIR="$(cargo metadata --manifest-path "$ROOT/rust/Cargo.toml" --no-deps --format-version 1 | python3 -c 'import json,sys; print(json.load(sys.stdin)["target_directory"])')"

RUST_DYLIBS=()
if [[ "$HAS_ARM64" -eq 1 ]] && printf '%s\n' "$INSTALLED_RUST_TARGETS" | grep -qx 'aarch64-apple-darwin'; then
  echo "Building Rust bridge (aarch64-apple-darwin)..."
  cargo rustc --manifest-path "$ROOT/rust/Cargo.toml" -p ginkgo_flutter_bridge --lib --crate-type cdylib --release --locked --target aarch64-apple-darwin
  RUST_DYLIBS+=("$TARGET_DIR/aarch64-apple-darwin/release/libginkgo_flutter_bridge.dylib")
fi

if [[ "$HAS_X86_64" -eq 1 ]] && printf '%s\n' "$INSTALLED_RUST_TARGETS" | grep -qx 'x86_64-apple-darwin'; then
  echo "Building Rust bridge (x86_64-apple-darwin)..."
  cargo rustc --manifest-path "$ROOT/rust/Cargo.toml" -p ginkgo_flutter_bridge --lib --crate-type cdylib --release --locked --target x86_64-apple-darwin
  RUST_DYLIBS+=("$TARGET_DIR/x86_64-apple-darwin/release/libginkgo_flutter_bridge.dylib")
fi

if [[ "${#RUST_DYLIBS[@]}" -eq 0 ]]; then
  echo "ERROR: No matching Rust macOS targets built." >&2
  exit 1
fi

if [[ "${#RUST_DYLIBS[@]}" -eq 2 ]]; then
  ARCH_LABEL="universal"
else
  ARCH_LABEL="arm64"
fi

FW="$APP/Contents/Frameworks/ginkgo_flutter_bridge.framework"
rm -rf "$FW"
mkdir -p "$FW/Versions/A/Resources"

lipo -create "${RUST_DYLIBS[@]}" -output "$FW/Versions/A/ginkgo_flutter_bridge"
chmod +x "$FW/Versions/A/ginkgo_flutter_bridge"

cat > "$FW/Versions/A/Resources/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>en</string>
  <key>CFBundleExecutable</key>
  <string>ginkgo_flutter_bridge</string>
  <key>CFBundleIdentifier</key>
  <string>cn.edu.buaa.ginkgo.mirror.bridge</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>ginkgo_flutter_bridge</string>
  <key>CFBundlePackageType</key>
  <string>FMWK</string>
  <key>CFBundleShortVersionString</key>
  <string>${VERSION}</string>
  <key>CFBundleVersion</key>
  <string>${BUILD_NUMBER}</string>
  <key>MinimumOSVersion</key>
  <string>10.15</string>
</dict>
</plist>
EOF

ln -s A "$FW/Versions/Current"
ln -s Versions/Current/ginkgo_flutter_bridge "$FW/ginkgo_flutter_bridge"
ln -s Versions/Current/Resources "$FW/Resources"

install_name_tool -id "@rpath/ginkgo_flutter_bridge.framework/Versions/A/ginkgo_flutter_bridge" "$FW/Versions/A/ginkgo_flutter_bridge"

echo "Checking otool -L for ginkgo_flutter_bridge:"
OTOOL_OUT="$(otool -L "$FW/Versions/A/ginkgo_flutter_bridge")"
echo "$OTOOL_OUT"
if printf '%s\n' "$OTOOL_OUT" | grep -E '^[[:space:]]+(/opt/homebrew|/Users/)'; then
  echo "ERROR: Forbidden non-system library path in ginkgo_flutter_bridge!" >&2
  exit 1
fi

if security find-identity -p codesigning 2>/dev/null | grep -q "Ginkgo Local Signing"; then
  IDENTITY="Ginkgo Local Signing"
else
  IDENTITY="-"
fi
echo "Signing identity: $IDENTITY"

codesign --force --sign "$IDENTITY" --timestamp=none "$FW/Versions/A/ginkgo_flutter_bridge"
codesign --force --sign "$IDENTITY" --timestamp=none "$FW"

if [[ -d "$APP/Contents/Frameworks" ]]; then
  while IFS= read -r -d '' item; do
    codesign --force --sign "$IDENTITY" --timestamp=none "$item"
  done < <(find "$APP/Contents/Frameworks" -maxdepth 1 \( -name '*.framework' -o -name '*.dylib' \) ! -name 'ginkgo_flutter_bridge.framework' -print0)
fi

# Build a complete multi-resolution AppIcon.icns (16px through 1024px) from
# AppIcon.appiconset so legacy & Dock icon lookups always have full-res artwork
# alongside Assets.car, then bump the bundle mtime to invalidate stale caches.
ICONSET_SRC="$ROOT/flutter/macos/Runner/Assets.xcassets/AppIcon.appiconset"
if [[ -d "$ICONSET_SRC" ]] && command -v iconutil >/dev/null 2>&1; then
  ICON_TMP="$(mktemp -d)"
  ICONSET_DIR="$ICON_TMP/AppIcon.iconset"
  mkdir -p "$ICONSET_DIR"
  cp "$ICONSET_SRC/AppIcon-16.png" "$ICONSET_DIR/icon_16x16.png"
  cp "$ICONSET_SRC/AppIcon-32.png" "$ICONSET_DIR/icon_16x16@2x.png"
  cp "$ICONSET_SRC/AppIcon-32-1.png" "$ICONSET_DIR/icon_32x32.png"
  cp "$ICONSET_SRC/AppIcon-64.png" "$ICONSET_DIR/icon_32x32@2x.png"
  cp "$ICONSET_SRC/AppIcon-128.png" "$ICONSET_DIR/icon_128x128.png"
  cp "$ICONSET_SRC/AppIcon-256.png" "$ICONSET_DIR/icon_128x128@2x.png"
  cp "$ICONSET_SRC/AppIcon-256-1.png" "$ICONSET_DIR/icon_256x256.png"
  cp "$ICONSET_SRC/AppIcon-512.png" "$ICONSET_DIR/icon_256x256@2x.png"
  cp "$ICONSET_SRC/AppIcon-512-1.png" "$ICONSET_DIR/icon_512x512.png"
  cp "$ICONSET_SRC/AppIcon-1024.png" "$ICONSET_DIR/icon_512x512@2x.png"
  iconutil -c icns "$ICONSET_DIR" -o "$APP/Contents/Resources/AppIcon.icns"
  rm -rf "$ICON_TMP"
fi
bash scripts/build-update-helper.sh "$APP/Contents/Helpers/GinkgoUpdater.app" "$IDENTITY" $APP_ARCHS
touch "$APP"

codesign --force --sign "$IDENTITY" --timestamp=none --entitlements "$ROOT/flutter/macos/Runner/Release.entitlements" "$APP"
codesign --verify --deep --strict -vv "$APP"

echo "Checking Info.plist version and icon:"
/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Print :CFBundleVersion" "$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Print :CFBundleIconFile" "$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Print :CFBundleIconName" "$APP/Contents/Info.plist"
ls -lh "$APP/Contents/Resources/AppIcon.icns" "$APP/Contents/Resources/Assets.car"

# Isolated runtime smoke test outside the repo so non-packaged FRB fallback cannot trigger
SMOKE_DIR="/tmp/ginkgo-macos-smoke"
rm -rf "$SMOKE_DIR"
mkdir -p "$SMOKE_DIR"
cp -R "$APP" "$SMOKE_DIR/Ginkgo.app"
SMOKE_LOG="$SMOKE_DIR/smoke.log"
"$SMOKE_DIR/Ginkgo.app/Contents/MacOS/Ginkgo" >"$SMOKE_LOG" 2>&1 &
SMOKE_PID=$!
sleep 4
if ! kill -0 "$SMOKE_PID" 2>/dev/null; then
  echo "ERROR: Smoke test process exited prematurely!" >&2
  cat "$SMOKE_LOG" >&2 || true
  rm -rf "$SMOKE_DIR"
  exit 1
fi
if grep -iE '(dlopen|panic|Failed to load dynamic library|Library not loaded)' "$SMOKE_LOG"; then
  echo "ERROR: Smoke test log reported FFI/dlopen/panic error!" >&2
  cat "$SMOKE_LOG" >&2 || true
  kill "$SMOKE_PID" 2>/dev/null || true
  rm -rf "$SMOKE_DIR"
  exit 1
fi
kill "$SMOKE_PID" 2>/dev/null || true
wait "$SMOKE_PID" 2>/dev/null || true
echo "Smoke test passed (process stayed alive 4s with clean log)."
rm -rf "$SMOKE_DIR"

OUT_DIR="${GINKGO_MACOS_OUT_DIR:-$ROOT/artifacts/local/macos-release}"
mkdir -p "$OUT_DIR"
OUT_DMG="$OUT_DIR/Ginkgo-${VERSION}-macos-${ARCH_LABEL}.dmg"
rm -f "$OUT_DMG" "${OUT_DMG}.sha256"

STAGE_DIR="$(mktemp -d)"
cleanup_stage() {
  rm -rf "$STAGE_DIR"
}
trap cleanup_stage EXIT

cp -R "$APP" "$STAGE_DIR/"
ln -s /Applications "$STAGE_DIR/Applications"

hdiutil create -volname "Ginkgo ${VERSION}" -srcfolder "$STAGE_DIR" -ov -format UDZO "$OUT_DMG"
codesign --force --sign "$IDENTITY" --timestamp=none "$OUT_DMG"
hdiutil verify "$OUT_DMG"

MOUNT_POINT="$(mktemp -d)"
hdiutil attach "$OUT_DMG" -mountpoint "$MOUNT_POINT" -nobrowse -readonly
if [[ ! -d "$MOUNT_POINT/Ginkgo.app" || ! -L "$MOUNT_POINT/Applications" ]]; then
  hdiutil detach "$MOUNT_POINT" || true
  rmdir "$MOUNT_POINT" || true
  echo "ERROR: Mounted DMG missing Ginkgo.app or Applications symlink" >&2
  exit 1
fi
codesign --verify --deep --strict -vv "$MOUNT_POINT/Ginkgo.app"
hdiutil detach "$MOUNT_POINT"
rmdir "$MOUNT_POINT"

shasum -a 256 "$OUT_DMG" | awk -v name="$(basename "$OUT_DMG")" '{print $1 "  " name}' > "${OUT_DMG}.sha256"
echo "Successfully built and verified: $OUT_DMG"
cat "${OUT_DMG}.sha256"
ls -lh "$OUT_DMG"
