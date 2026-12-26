"""Measure the macOS software-rendered Flutter process, not an AppKit Release build."""
import argparse
import json
import os
from pathlib import Path
import statistics
import subprocess
import tempfile
import time


def compile_dart(cache, project, output):
    packages = project / ".dart_tool/package_config.json"
    driver = Path(__file__).resolve().with_suffix(".dart")
    result = subprocess.run([
        cache / "dart-sdk/bin/dartaotruntime",
        cache / "dart-sdk/bin/snapshots/frontend_server_aot.dart.snapshot",
        "--sdk-root", str(cache / "artifacts/engine/common/flutter_patched_sdk") + "/",
        "--target=flutter", "--packages", packages,
        "--output-dill", output, "--no-link-platform", driver,
    ], cwd=project, stdout=subprocess.PIPE, text=True)
    if result.returncode or not output.exists():
        raise RuntimeError(result.stdout)


def sample(engine, project, dill, assets, bridge, root, idle_ms):
    env = dict(os.environ, GINKGO_SYNTH_ROOT=str(root), GINKGO_HOST_BRIDGE=str(bridge),
               GINKGO_BENCH_IDLE_MS=str(idle_ms))
    command = [
        engine / "flutter_tester", "--disable-vm-service",
        f"--icu-data-file-path={engine}/icudtl.dat", "--enable-software-rendering",
        "--skia-deterministic-rendering", "--non-interactive",
        "--packages=.dart_tool/package_config.json", f"--flutter-assets-dir={assets}", dill,
    ]
    start = time.time_ns() // 1000
    result = subprocess.run(command, cwd=project, env=env, stdout=subprocess.PIPE,
                            text=True, check=True, timeout=20)
    report = json.loads(result.stdout.strip().splitlines()[-1])
    if not start <= report["dart_us"] <= report["ready_us"] <= report["raster_us"]:
        raise ValueError(f"Inconsistent frame timestamps: {report}")
    return {
        "process_to_frame_ms": (report["raster_us"] - start) / 1000,
        "dart_to_ready_ms": (report["ready_us"] - report["dart_us"]) / 1000,
        "rss_mib": report["rss_bytes"] / 2**20,
        "peak_mib": report["peak_bytes"] / 2**20,
        "support_calls": report["paths"],
        "gate_rebuilt": int(report["gate_rebuilt"]),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sdk", required=True, type=Path)
    parser.add_argument("--assets", required=True, type=Path, help="Flutter assets with project fonts")
    parser.add_argument("--bridge", required=True, type=Path, help="Matching host Rust dynamic library")
    parser.add_argument("--before", required=True, type=Path, help="Baseline flutter/ directory")
    parser.add_argument("--after", required=True, type=Path, help="Candidate flutter/ directory")
    parser.add_argument("--pairs", type=int, default=12)
    parser.add_argument("--idle-ms", type=int, default=350, help="Wait after the update result")
    args = parser.parse_args()
    if not 350 <= args.idle_ms <= 8000:
        parser.error("--idle-ms must be in 350..8000")
    if args.pairs < 1:
        parser.error("--pairs must be positive")
    cache = args.sdk.resolve() / "bin/cache"
    engine = cache / "artifacts/engine/darwin-x64"
    assets, bridge = args.assets.resolve(), args.bridge.resolve()
    if not bridge.is_file() or not (assets / "FontManifest.json").is_file():
        parser.error("Missing Rust library or Flutter font manifest")
    projects = [args.before.resolve(), args.after.resolve()]
    results = [[], []]
    with tempfile.TemporaryDirectory(prefix="ginkgo-startup-") as directory:
        work = Path(directory)
        root = work / "synthetic"
        root.mkdir()
        (root / "display-preferences-v1.json").write_text(
            '{"v":1,"textSize":1.0,"appearance":"system","explicitSignOut":false}')
        for i, project in enumerate(projects):
            compile_dart(cache, project, work / f"{i}.dill")
        for pair in range(args.pairs + 1):
            for i in ([0, 1] if pair % 2 else [1, 0]):
                data = sample(engine, projects[i], work / f"{i}.dill", assets, bridge, root, args.idle_ms)
                if pair:  # Warm the file cache once for each build.
                    results[i].append(data)
                    print(json.dumps({"pair": pair, "idle_ms": args.idle_ms, "side": ["before", "after"][i], **data}), flush=True)
    for i, rows in enumerate(results):
        print(json.dumps({"median": ["before", "after"][i],
                          **{key: statistics.median(r[key] for r in rows) for key in rows[0]}}))


if __name__ == "__main__":
    main()
