#!/usr/bin/env bash
# Build and verify a signed ARM64 production Android release APK.
# Shared by local maintainer releases and .github/workflows/android-release.yml.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

source "$ROOT/scripts/rust-toolchain-env.sh"

OUT_DIR="${1:-$ROOT/artifacts/local/android-release}"
mkdir -p "$OUT_DIR"

SIGNING_FILE="${GINKGO_ANDROID_SIGNING_PROPERTIES:-$HOME/.config/ginkgo/android-alpha/signing.properties}"
if [[ ! -f "$SIGNING_FILE" ]]; then
  echo "ERROR: External Android signing properties not found at $SIGNING_FILE" >&2
  echo "Refusing to build an Android release without external signing." >&2
  exit 1
fi
export GINKGO_ANDROID_SIGNING_PROPERTIES="$SIGNING_FILE"

PUBSPEC_VERSION="$(sed -n 's/^version: *//p' "$ROOT/flutter/pubspec.yaml" | head -n 1 | tr -d '[:space:]')"
VERSION="${PUBSPEC_VERSION%%+*}"
BUILD_NUMBER="${PUBSPEC_VERSION#*+}"

if [[ -n "${GINKGO_EXPECTED_TAG:-}" ]]; then
  TAG_VERSION="${GINKGO_EXPECTED_TAG#android-v}"
  if [[ "$VERSION" != "$TAG_VERSION" ]]; then
    echo "ERROR: pubspec version $VERSION does not match tag $GINKGO_EXPECTED_TAG" >&2
    exit 1
  fi
fi

SDK_ROOT="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}}"
BUILD_TOOLS="$SDK_ROOT/build-tools/36.0.0"
for tool in aapt zipalign apksigner; do
  if [[ ! -x "$BUILD_TOOLS/$tool" ]]; then
    echo "ERROR: Missing Android build-tool: $BUILD_TOOLS/$tool" >&2
    exit 1
  fi
done

run_no_proxy() {
  env -u http_proxy -u https_proxy -u HTTP_PROXY -u HTTPS_PROXY -u all_proxy -u ALL_PROXY "$@"
}

echo "Building signed Android ARM64 Release APK: $VERSION (+$BUILD_NUMBER)"

# --pub is deliberate: --no-pub skips production plugin regeneration and could
# leave integration_test in GeneratedPluginRegistrant.java after device tests.
# Clear proxy variables so Flutter's internal pub step does not hit a local
# proxy with an untrusted certificate.
(
  cd "$ROOT/flutter"
  run_no_proxy flutter build apk --release --target-platform android-arm64 --target lib/main.dart --pub
)

APK="$ROOT/flutter/build/app/outputs/flutter-apk/app-release.apk"
if [[ ! -f "$APK" ]]; then
  echo "ERROR: Built release APK not found at $APK" >&2
  exit 1
fi

REGISTRANT="$ROOT/flutter/android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java"
if grep -q "integration_test" "$REGISTRANT"; then
  echo "ERROR: GeneratedPluginRegistrant references integration_test; not a production build." >&2
  exit 1
fi

BADGING="$("$BUILD_TOOLS/aapt" dump badging "$APK")"
PACKAGE_LINE="$(printf '%s\n' "$BADGING" | grep -m1 '^package:')"
echo "$PACKAGE_LINE"
printf '%s\n' "$PACKAGE_LINE" | grep -q "versionName='$VERSION'" || {
  echo "ERROR: APK versionName does not match $VERSION" >&2
  exit 1
}
printf '%s\n' "$PACKAGE_LINE" | grep -q "versionCode='$BUILD_NUMBER'" || {
  echo "ERROR: APK versionCode does not match $BUILD_NUMBER" >&2
  exit 1
}
if printf '%s\n' "$BADGING" | grep -q '^application-debuggable'; then
  echo "ERROR: Release APK is debuggable." >&2
  exit 1
fi

NATIVE="$(printf '%s\n' "$BADGING" | grep -m1 '^native-code:' | sed 's/^native-code: //')"
echo "native-code: $NATIVE"
if [[ "$NATIVE" != "'arm64-v8a'" ]]; then
  echo "ERROR: Expected only 'arm64-v8a', got: $NATIVE" >&2
  exit 1
fi

"$BUILD_TOOLS/zipalign" -c -P 16 -v 4 "$APK" >/dev/null
"$BUILD_TOOLS/apksigner" verify --print-certs "$APK"

ARTIFACT_NAME="Ginkgo-${VERSION}-android-arm64.apk"
DEST_APK="$OUT_DIR/$ARTIFACT_NAME"
cp "$APK" "$DEST_APK"

if command -v sha256sum >/dev/null 2>&1; then
  SHA256="$(sha256sum "$DEST_APK" | awk '{print $1}')"
else
  SHA256="$(shasum -a 256 "$DEST_APK" | awk '{print $1}')"
fi

printf '%s  %s\n' "$SHA256" "$ARTIFACT_NAME" | tee "$OUT_DIR/${ARTIFACT_NAME}.sha256" "$OUT_DIR/checksums.txt"
ls -lh "$DEST_APK"
