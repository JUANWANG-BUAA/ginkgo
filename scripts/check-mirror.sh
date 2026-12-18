#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/rust-toolchain-env.sh

run_local_no_proxy() {
  env -u http_proxy -u https_proxy -u HTTP_PROXY -u HTTPS_PROXY -u all_proxy -u ALL_PROXY "$@"
}

ensure_pub_resolved() {
  local dir="$1"
  local tool="$2"
  local cfg="$dir/.dart_tool/package_config.json"
  if [[ -f "$cfg" && "$cfg" -nt "$dir/pubspec.yaml" && ( ! -f "$dir/pubspec.lock" || "$cfg" -nt "$dir/pubspec.lock" ) ]]; then
    return 0
  fi
  (
    cd "$dir"
    if [[ "$tool" == "flutter" ]]; then
      flutter pub get --offline || flutter pub get
    else
      dart pub get --offline || dart pub get
    fi
  )
}

session_regressions_hash() {
  python3 - <<'PY'
import hashlib
from pathlib import Path

h = hashlib.sha256()
roots = [
    Path("rust/Cargo.toml"),
    Path("rust/Cargo.lock"),
    Path("rust/rust-toolchain.toml"),
    Path(".cargo/config.toml"),
    Path("rust/crates/ginkgo_domain"),
    Path("rust/crates/ginkgo_upstream"),
    Path("fixtures"),
    Path("scripts/check-session-regressions.py"),
]
files = []
for root in roots:
    if root.is_file():
        files.append(root)
    elif root.is_dir():
        for p in sorted(root.rglob("*")):
            if p.is_file() and "__pycache__" not in p.parts:
                files.append(p)
for p in sorted(set(files)):
    h.update(str(p).encode("utf-8"))
    h.update(b"\0")
    h.update(p.read_bytes())
    h.update(b"\0")
print(h.hexdigest())
PY
}

python3 scripts/check-network-freeze.py
python3 scripts/check-network-freeze-test.py
python3 scripts/check-mirror-architecture.py
python3 scripts/check-mirror-architecture-test.py
python3 scripts/generate-interface-index-test.py
python3 scripts/check-design-tokens.py
python3 scripts/check-design-tokens-test.py
python3 scripts/check-ui-language.py
python3 scripts/check-ui-language-test.py
python3 scripts/check-mirror-windows-cmake-test.py
python3 scripts/check-test-quality.py
python3 scripts/check-test-quality-test.py
python3 scripts/summarize-test-report-test.py
python3 scripts/generate-interface-index.py --check
python3 scripts/architecture/check_snapshot.py
python3 scripts/check-api-doc-test.py
python3 scripts/check-api-doc.py
node --test scripts/check-landing-test.cjs
python3 scripts/check-contracts-test.py
python3 scripts/check-session-verifiers-test.py
python3 scripts/check-contracts.py

bridge_target="$(cargo metadata --manifest-path rust/Cargo.toml --no-deps --format-version 1 | python3 -c 'import json,sys; print(json.load(sys.stdin)["target_directory"])')"

cargo fmt --manifest-path rust/Cargo.toml --all --check
cargo clippy --manifest-path rust/Cargo.toml --workspace --all-targets --all-features --locked -- -D warnings
run_local_no_proxy cargo test --manifest-path rust/Cargo.toml -p ginkgo_core --no-default-features --locked
run_local_no_proxy cargo test --manifest-path rust/Cargo.toml -p ginkgo_upstream --features network --locked

# Run frozen session mutation checks whenever any input changes (or in CI / forced).
# Disable incremental compilation during the throwaway temp-dir copy and prune any
# temp-path artifacts added to target/debug/deps so rust/target never bloats.
regressions_stamp="$bridge_target/.session-regressions.passed.sha256"
regressions_hash="$(session_regressions_hash)"
if [[ -z "${CI:-}" && -z "${GINKGO_FORCE_SESSION_REGRESSIONS:-}" && -f "$regressions_stamp" && "$(cat "$regressions_stamp")" == "$regressions_hash" ]]; then
  echo "Session regression suite unchanged since last pass (set GINKGO_FORCE_SESSION_REGRESSIONS=1 to re-run)."
else
  deps_dir="$bridge_target/debug/deps"
  deps_before="$(mktemp)"
  if [[ -d "$deps_dir" ]]; then
    ls -1 "$deps_dir" > "$deps_before"
  fi
  CARGO_INCREMENTAL=0 CARGO_PROFILE_DEV_DEBUG=line-tables-only run_local_no_proxy python3 scripts/check-session-regressions.py
  if [[ -d "$deps_dir" ]]; then
    python3 - "$deps_before" "$deps_dir" <<'PY'
import os, sys
before = set(open(sys.argv[1]).read().splitlines())
deps = sys.argv[2]
removed = 0
for entry in os.scandir(deps):
    if entry.name not in before and entry.is_file(follow_symlinks=False):
        try:
            os.unlink(entry.path)
            removed += 1
        except OSError:
            pass
if removed:
    print(f"Pruned {removed} throwaway session-regression artifacts from {deps}")
PY
  fi
  rm -f "$deps_before"
  mkdir -p "$bridge_target"
  printf '%s\n' "$regressions_hash" > "$regressions_stamp"
fi

run_local_no_proxy cargo test --manifest-path rust/Cargo.toml --workspace --locked
case "$(uname -s)" in
  Darwin) bridge_library=libginkgo_flutter_bridge.dylib ;;
  Linux) bridge_library=libginkgo_flutter_bridge.so ;;
  *) bridge_library= ;;
esac
if [[ -n "$bridge_library" ]]; then
  # Host Flutter tests only load the cdylib; avoid archiving the huge unused staticlib.
  cargo rustc --manifest-path rust/Cargo.toml -p ginkgo_flutter_bridge --lib --crate-type cdylib --locked
  export GINKGO_HOST_BRIDGE="$bridge_target/debug/$bridge_library"
  test -f "$GINKGO_HOST_BRIDGE"
fi

ensure_pub_resolved flutter flutter
ensure_pub_resolved flutter/rust_builder/cargokit/build_tool dart

cpu_count="$(getconf _NPROCESSORS_ONLN 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 4)"
flutter_jobs=$(( cpu_count * 2 / 3 ))
if (( flutter_jobs < 4 )); then flutter_jobs=4; fi
if (( flutter_jobs > 12 )); then flutter_jobs=12; fi

report_dir=""
report_json=""
if [[ -n "${GINKGO_TEST_REPORT_DIR:-}" ]]; then
  mkdir -p "$GINKGO_TEST_REPORT_DIR"
  report_dir="$(cd "$GINKGO_TEST_REPORT_DIR" && pwd)"
  report_json="$report_dir/flutter-test-results.jsonl"
fi

cd flutter
# Dependencies were resolved explicitly above. Do not make analysis/tests start
# a second online resolution (and hang before any test executes on a weak link).
flutter analyze --no-pub
flutter_test_args=(test --no-pub -j "$flutter_jobs")
if [[ -n "${GINKGO_COVERAGE:-}" ]]; then
  flutter_test_args+=(--coverage)
fi
if [[ -n "$report_json" ]]; then
  flutter_test_args+=(--file-reporter "json:$report_json")
fi
flutter_test_args+=(test)
flutter_rc=0
run_local_no_proxy flutter "${flutter_test_args[@]}" || flutter_rc=$?
cd ..
if [[ -n "${GINKGO_COVERAGE:-}" || -n "$report_dir" ]]; then
  summary_args=(--report-only)
  if [[ -n "$report_json" && -f "$report_json" ]]; then
    summary_args+=(--json "$report_json" --junit "$report_dir/junit.xml" --markdown "$report_dir/summary.md")
  fi
  if [[ -n "${GINKGO_COVERAGE:-}" && -f flutter/coverage/lcov.info ]]; then
    summary_args+=(--lcov flutter/coverage/lcov.info)
  fi
  if (( ${#summary_args[@]} > 1 )); then
    python3 scripts/summarize-test-report.py "${summary_args[@]}"
  fi
fi
if (( flutter_rc != 0 )); then
  exit "$flutter_rc"
fi
frb_drift_hash() {
  python3 - <<'PY'
import hashlib
from pathlib import Path

h = hashlib.sha256()
roots = [
    Path("flutter/flutter_rust_bridge.yaml"),
    Path("rust/crates/ginkgo_flutter_bridge/src"),
    Path("flutter/lib/src/rust"),
]
files = []
for root in roots:
    if root.is_file():
        files.append(root)
    elif root.is_dir():
        for p in sorted(root.rglob("*")):
            if p.is_file():
                files.append(p)
for p in sorted(set(files)):
    h.update(str(p).encode("utf-8"))
    h.update(b"\0")
    h.update(p.read_bytes())
    h.update(b"\0")
print(h.hexdigest())
PY
}

# Keep the local baseline as strong as CI: regenerate the FRB bindings when the
# pinned codegen is already installed and fail if anything drifts. CI (bindings
# job) installs the codegen itself; locally we skip redundant codegen when inputs
# and outputs are unchanged since the last pass (set GINKGO_FORCE_FRB_CHECK=1 to force).
if command -v flutter_rust_bridge_codegen >/dev/null 2>&1; then
  frb_stamp="$bridge_target/.frb-drift.passed.sha256"
  frb_hash="$(frb_drift_hash)"
  if [[ -z "${CI:-}" && -z "${GINKGO_FORCE_FRB_CHECK:-}" && -f "$frb_stamp" && "$(cat "$frb_stamp")" == "$frb_hash" ]]; then
    echo "FRB bindings unchanged since last verified pass (set GINKGO_FORCE_FRB_CHECK=1 to re-run)."
  else
    # Compare generation with the current tree, not HEAD: uncommitted API changes
    # legitimately change bindings, but a second generation must be identical.
    bindings_before="$(mktemp -d)"
    trap 'rm -rf "$bindings_before"' EXIT
    cp -R flutter/lib/src/rust "$bindings_before/dart"
    cp rust/crates/ginkgo_flutter_bridge/src/frb_generated.rs "$bindings_before/frb_generated.rs"
    bash scripts/generate-mirror-bridge.sh
    diff -r "$bindings_before/dart" flutter/lib/src/rust
    diff "$bindings_before/frb_generated.rs" rust/crates/ginkgo_flutter_bridge/src/frb_generated.rs
    mkdir -p "$bridge_target"
    printf '%s\n' "$frb_hash" > "$frb_stamp"
  fi
else
  echo 'flutter_rust_bridge_codegen not installed locally; FRB drift check runs in CI only.'
fi
