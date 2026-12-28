#!/usr/bin/env python3
"""Synthetic native handoff. No real Ginkgo install, account, or network access."""
import hashlib
import os
from pathlib import Path
import plistlib
import secrets
import shutil
import subprocess
import sys
import tempfile
import time
import zipfile


ROOT = Path(__file__).resolve().parents[1]
MAC = sys.platform == "darwin"
BINARY = "Contents/MacOS/Ginkgo" if MAC else "ginkgo_mirror.exe"
STUB = r"""
use std::{env, fs, path::PathBuf, thread, time::Duration};
fn main() {
    let cache = PathBuf::from(env::var_os("TEST_UPDATE_CACHE").unwrap());
    if let Ok(token) = env::var("GINKGO_UPDATE_TOKEN") {
        if env::var("TEST_UPDATE_MODE").unwrap() == "fail" {
            std::process::exit(3);
        }
        fs::write(cache.join(format!("healthy-{token}")), "0.1.0-beta.18").unwrap();
        thread::sleep(Duration::from_secs(2));
    } else if env::var_os("GINKGO_UPDATE_RESTORED").is_some() {
        fs::write(cache.join("restored"), "v1").unwrap();
    }
}
"""


def make_package(work, app, stub):
    package = work / "package"
    new = package / "Ginkgo.app" if MAC else package
    (new / BINARY).parent.mkdir(parents=True)
    shutil.copy2(stub, new / BINARY)
    if MAC:
        (new / "Contents/Info.plist").write_bytes(plistlib.dumps({
            "CFBundleExecutable": "Ginkgo", "CFBundleName": "Ginkgo", "CFBundlePackageType": "APPL",
            "CFBundleVersion": "28", "CFBundleIdentifier": "cn.edu.buaa.ginkgo.mirror"}))
        (new / "Contents/Resources").mkdir()
        (new / "Contents/Resources/version").write_text("v2")
        subprocess.run(["codesign", "--force", "--sign", "-", str(new)], check=True)
        image = work / "test.dmg"
        subprocess.run(["hdiutil", "create", "-srcfolder", str(package), "-format", "UDZO", str(image)], check=True)
    else:
        (new / "data").mkdir()
        (new / "data/app.so").write_text("v2")
        for name in ("ginkgo_updater.exe", "LICENSE", "flutter_windows.dll", "ginkgo_flutter_bridge.dll",
                     "file_selector_windows_plugin.dll", "url_launcher_windows_plugin.dll"):
            (new / name).write_bytes(b"test")
            (app / name).write_bytes(b"old")
        image = work / "test.zip"
        with zipfile.ZipFile(image, "w") as archive:
            for f in new.rglob("*"):
                if f.is_file():
                    archive.write(f, f.relative_to(new))
    return image


def exercise(directory, mode):
    work = Path(directory).resolve()
    app, cache = work / ("Ginkgo.app" if MAC else "Test App"), work / "updates"
    cache.mkdir()
    (app / BINARY).parent.mkdir(parents=True)
    marker = app / ("Contents/Resources/version" if MAC else "data/app.so")
    marker.parent.mkdir(exist_ok=True)
    marker.write_text("v1")
    stub = work / "stub.rs"
    stub.write_text(STUB)
    subprocess.run(["rustc", "--edition=2024", str(stub), "-o", str(app / BINARY)], check=True)
    helper = app / "Contents/MacOS/replace" if MAC else cache / "replace.exe"
    subprocess.run(["rustc", "--edition=2024", "--cfg", "update_test_console", str(ROOT / "packaging/updater/main.rs"), "-o", str(helper)], check=True)
    image = make_package(work, app, app / BINARY)
    digest = hashlib.sha256(image.read_bytes()).hexdigest()
    package = image.rename(cache / (digest + image.suffix))
    nonce = secrets.token_hex(16)
    env = dict(os.environ, TEST_UPDATE_CACHE=str(cache), TEST_UPDATE_MODE=mode)
    with subprocess.Popen([sys.executable, "-c", "import time; time.sleep(90)"]) as parent:
        try:
            with subprocess.Popen([str(helper), str(app), str(package), digest, "0.1.0-beta.18",
                                   nonce, str(parent.pid)], env=env, cwd=cache) as installer:
                signal = cache / ("ready-" + nonce)
                for _ in range(300):
                    if signal.exists() and signal.stat().st_size or installer.poll() is not None:
                        break
                    time.sleep(0.1)
                parent.terminate()
                parent.wait(timeout=5)
                assert signal.read_text() == "ok"
                status = installer.wait(timeout=100)
                assert status == (0 if mode == "ok" else 1), (mode, status)
        finally:
            if parent.poll() is None:
                parent.terminate()
    time.sleep(3)
    assert marker.read_text() == ("v2" if mode == "ok" else "v1")
    assert (cache / "restored").exists() == (mode == "fail")
    assert not list((work if MAC else app).glob(".ginkgo-backup-*"))
    print(f"{sys.platform} {mode}: verified simulated program replacement and launch")


if __name__ == "__main__":
    if not MAC and os.name != "nt":
        sys.exit("Run on macOS or Windows")
    for scenario in ("ok", "fail"):
        with tempfile.TemporaryDirectory(prefix="ginkgo-update-") as root:
            exercise(root, scenario)
