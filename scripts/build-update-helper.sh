#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/rust-toolchain-env.sh
helper="${1:?path to GinkgoUpdater.app}"
identity="${2:--}"
shift 2
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
mkdir -p "$helper/Contents/MacOS" "$helper/Contents/Resources"
cp packaging/updater/Info.plist "$helper/Contents/"
public=rust/crates/ginkgo_upstream/src/codecs/update-public.pem
if [[ -s "$public" ]]; then
  openssl rsa -pubin -in "$public" -RSAPublicKey_out -outform DER -out "$helper/Contents/Resources/update.der"
fi
for arch in "$@"; do
  case "$arch" in
    arm64) target=aarch64-apple-darwin ;;
    x86_64) target=x86_64-apple-darwin ;;
    *) exit 1 ;;
  esac
  rustc --edition=2024 --target "$target" -O packaging/updater/main.rs -o "$temp/replace-$arch"
  xcrun swiftc -target "$arch-apple-macos11.0" -O packaging/updater/Launcher.swift -o "$temp/launcher-$arch"
done
lipo -create "$temp"/replace-* -output "$helper/Contents/MacOS/replace"
lipo -create "$temp"/launcher-* -output "$helper/Contents/MacOS/GinkgoUpdater"
codesign --force --sign "$identity" --timestamp=none "$helper/Contents/MacOS/replace"
codesign --force --sign "$identity" --timestamp=none "$helper"
codesign --verify --deep --strict "$helper"
