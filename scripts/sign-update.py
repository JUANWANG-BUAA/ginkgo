#!/usr/bin/env python3
"""Sign exact release artifacts. Only the job producing release notes needs the private key."""
import argparse
import base64
import hashlib
import os
from pathlib import Path
import re
import subprocess
import tempfile

PUBLIC = Path(__file__).resolve().parents[1] / "rust/crates/ginkgo_upstream/src/codecs/update-public.pem"
SUFFIXES = {
    "android": ["android-arm64.apk"],
    "desktop": ["macos-universal.dmg", "windows-x64-setup.exe", "windows-x64.zip"],
}


def sign(kind, directory, notes, output, public=PUBLIC):
    raw = os.environ.pop("GINKGO_UPDATE_SIGNING_KEY", "")
    if not raw or not public.read_bytes().strip():
        raise SystemExit("Missing update signing key or pinned public key")
    version = re.search(r"^version: ([^+\s]+)\+\d+$", Path("flutter/pubspec.yaml").read_text(), re.M)[1]
    if not re.fullmatch(r"\d+\.\d+\.\d+(?:-[a-zA-Z0-9.-]+)?", version):
        raise SystemExit("Invalid release version")
    body = notes.read_text(encoding="utf-8").strip()
    if "<!-- ginkgo-v1" in body:
        raise SystemExit("Use the original unsigned release notes")
    comments = []
    with tempfile.TemporaryDirectory() as tmp:
        private = Path(tmp, "key")
        private.write_text(raw, encoding="ascii")
        private.chmod(0o600)
        for suffix in SUFFIXES[kind]:
            name = f"Ginkgo-{version}-{suffix}"
            path = directory / name
            size = path.stat().st_size
            if path.is_symlink() or not 1 <= size <= 268435456:
                raise SystemExit(f"Invalid package: {name}")
            digest = hashlib.sha256()
            with path.open("rb") as f:
                for chunk in iter(lambda: f.read(1024 * 1024), b""):
                    digest.update(chunk)
            message = f"Ginkgo-Update-v1\n{name}\n{size}\n{digest.hexdigest()}\n".encode("ascii")
            signature = subprocess.check_output(["openssl", "dgst", "-sha256", "-sign", str(private)], input=message)
            if len(signature) != 384:
                raise SystemExit("Requires RSA-3072")
            sig = Path(tmp, "proof")
            sig.write_bytes(signature)
            subprocess.run(["openssl", "dgst", "-sha256", "-verify", str(public), "-signature", str(sig)],
                           check=True, input=message)
            comments.append(f"<!-- ginkgo-v1 {name} {base64.b64encode(signature).decode()} -->")
    output.write_text(body + "\n\n" + "\n".join(comments) + "\n", encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("platform", choices=SUFFIXES)
    for key in ("directory", "notes", "output"):
        parser.add_argument(key, type=Path)
    args = parser.parse_args()
    sign(args.platform, args.directory, args.notes, args.output)
