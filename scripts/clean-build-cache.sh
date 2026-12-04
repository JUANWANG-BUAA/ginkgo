#!/usr/bin/env bash
# Safely reclaim disk space from Rust, Flutter, and Gradle intermediate build
# artifacts without touching source files, lockfiles, or artifacts/local backups.
#
# Usage:
#   bash scripts/clean-build-cache.sh            # Prune stale Rust/Flutter intermediates
#   bash scripts/clean-build-cache.sh --dry-run  # Report sizes without deleting
#   bash scripts/clean-build-cache.sh --full     # Full cargo clean + flutter build clean
set -euo pipefail
cd "$(dirname "$0")/.."

mode="stale"
for arg in "$@"; do
  case "$arg" in
    --dry-run) mode="dry-run" ;;
    --full) mode="full" ;;
    -h|--help)
      sed -n '2,9p' "$0"
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 2
      ;;
  esac
done

report_sizes() {
  local label="$1"
  echo "=== $label ==="
  du -sh rust/target flutter/build flutter/android/.gradle 2>/dev/null || true
}

report_sizes "Before cleanup"

if [[ "$mode" == "dry-run" ]]; then
  echo "Dry-run only; no files removed."
  exit 0
fi

if [[ "$mode" == "full" ]]; then
  rm -rf rust/target flutter/build flutter/android/.gradle
else
  # Remove orphaned incremental object files, unused staticlibs, and stale Android
  # intermediate copies while preserving Cargo/Gradle top-level structure.
  if [[ -d rust/target/debug ]]; then
    find rust/target/debug/deps -maxdepth 1 -type f \( -name '*.rcgu.o' -o -name 'libginkgo_flutter_bridge.a' \) -delete 2>/dev/null || true
    rm -rf rust/target/debug/incremental rust/target/debug/examples
  fi
  rm -rf flutter/build/app/intermediates flutter/build/rust_lib_ginkgo_mirror/intermediates
  if [[ -d flutter/build/rust_lib_ginkgo_mirror/build ]]; then
    find flutter/build/rust_lib_ginkgo_mirror/build -type d -name 'incremental' -exec rm -rf {} + 2>/dev/null || true
    find flutter/build/rust_lib_ginkgo_mirror/build -type f \( -name '*.rcgu.o' -o -name 'libginkgo_flutter_bridge.a' \) -delete 2>/dev/null || true
  fi
fi

report_sizes "After cleanup"
