#!/usr/bin/env bash
# Run curated synthetic module smoke integration tests on an isolated QA emulator.
# Never logs into real campus accounts and always restores a normal-entry Debug APK.
#
# Usage:
#   bash scripts/check-android-smoke.sh emulator-5580
#   bash scripts/check-android-smoke.sh emulator-5580 --only auth,cloud_print,today
set -euo pipefail
cd "$(dirname "$0")/.."
repo_root="$PWD"

device="${1:-emulator-5580}"
shift || true
only=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --only)
      if [[ $# -lt 2 || -z "${2:-}" ]]; then
        echo "Option --only requires a comma-separated module list." >&2
        exit 2
      fi
      only="$2"
      shift 2
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 2
      ;;
  esac
done

case "$device" in
  emulator-*) ;;
  *)
    echo "Refusing non-emulator target '$device'. Use an isolated QA emulator (emulator-*)." >&2
    exit 1
    ;;
esac

if [[ -n "${ANDROID_SDK_ROOT:-}" && -x "${ANDROID_SDK_ROOT}/platform-tools/adb" ]]; then
  adb="${ANDROID_SDK_ROOT}/platform-tools/adb"
elif [[ -n "${ANDROID_HOME:-}" && -x "${ANDROID_HOME}/platform-tools/adb" ]]; then
  adb="${ANDROID_HOME}/platform-tools/adb"
elif [[ -x "$HOME/Library/Android/sdk/platform-tools/adb" ]]; then
  adb="$HOME/Library/Android/sdk/platform-tools/adb"
else
  adb="$(command -v adb || true)"
fi
if [[ -z "$adb" || ! -x "$adb" ]]; then
  echo "adb not found; set ANDROID_SDK_ROOT or add platform-tools to PATH." >&2
  exit 1
fi
"$adb" -s "$device" get-state >/dev/null

ALL_MODULES=(
  auth
  today
  schedule
  grades
  homework
  library
  cloud_print
  bhpan
  tasks
  settings
)

selected=()
if [[ -n "$only" ]]; then
  IFS=',' read -r -a selected <<< "$only"
else
  selected=("${ALL_MODULES[@]}")
fi

restore_main_apk() {
  echo "Restoring normal-entry Android ARM64 Debug APK..."
  (
    cd "$repo_root/flutter"
    flutter build apk --debug --no-pub --target-platform android-arm64 --target lib/main.dart
  )
}
trap restore_main_apk EXIT

passed=0
failed=0
failed_list=()

cd "$repo_root/flutter"
for module in "${selected[@]}"; do
  test_file="integration_test/${module}_test.dart"
  if [[ ! -f "$test_file" ]]; then
    echo "Missing integration test file: flutter/$test_file" >&2
    failed=$((failed + 1))
    failed_list+=("$module (missing)")
    continue
  fi
  echo "=== [Android Smoke] $test_file on $device ==="
  if flutter test --no-pub "$test_file" -d "$device"; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    failed_list+=("$module")
  fi
done
cd "$repo_root"

echo ""
echo "Android smoke summary on $device: passed=$passed failed=$failed"
if (( failed > 0 )); then
  echo "Failed modules: ${failed_list[*]}" >&2
  exit 1
fi
