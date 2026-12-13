#!/usr/bin/env python3
"""Reject drift from the user-frozen Beta.9 network baseline, without HTTP."""

import hashlib
import json
import re
from pathlib import Path
from typing import TypedDict

ROOT = Path(__file__).resolve().parent.parent
BASELINE = "c4afc0c3f5edad5cded1352da5b536001edb430a"
TAG = "android-v0.1.0-beta.9"
MANIFEST = "docs/network-freeze.json"
APPROVED_REVISIONS = {
    "rust/Cargo.toml":
        "4330bf7af8a9ac38c4bde8e4690eb336acb706cb2eed88330d110e8f754ad501",
    "rust/crates/ginkgo_core/Cargo.toml":
        "c44cb09faf11af7aaf85f8ec7d335fb2574edc4b877a1cab6528bb997c37c58c",
    "rust/crates/ginkgo_domain/Cargo.toml":
        "fddea384f7d3692624119f59477403dae1ce1600f82836e95a7fd52ad024d8e4",
    "rust/crates/ginkgo_flutter_bridge/Cargo.toml":
        "129f3b1a6225075558ed7c7ca49752693340f278d7d3dae0c4d4dabd00efbc04",
    "rust/crates/ginkgo_flutter_bridge/src/api/live/session.rs":
        "3fff348a3b2251d39a7f8efd70e337ea3a0732c91ba7d05ef12e45e0442381b1",
    "rust/crates/ginkgo_runtime/Cargo.toml":
        "e38bcba4dc2b963c921ad9cf540f8eb02bb12492f931c74fa5144dec9653dc13",
    "rust/crates/ginkgo_upstream/Cargo.toml":
        "06c511d046c6dd96ced9568e14828cff0749db2b026599081c64cf7d1f575852",
    "rust/crates/ginkgo_upstream/src/adapters/reqwest_transport.rs":
        "54245491d5493157827bc1f1103188f3cc03b3281e1105efcc2e4bd74985674a",
    "rust/crates/ginkgo_upstream/src/adapters/reqwest_transport/lifecycle_tests.rs":
        "18f07ec6b9168bdb7552335bfe115ed5ad0c80a1e8ed1032a9d183393b0d1636",
    "rust/crates/ginkgo_upstream/src/auth/cas.rs":
        "9273dc0ebddad60c43d0064ce660978b69cb9ddae173d3cedc96966fba44dbee",
    "rust/crates/ginkgo_upstream/src/auth/login.rs":
        "1c0f6d5b7115182b69486fdf8e0483ac480b01311fff556fc0e194a40cc0d035",
    "rust/crates/ginkgo_upstream/src/auth/mod.rs":
        "203130f9f49e071fd443ada97a1353a23afd2fa435635aef855779c3b295e2f3",
    "rust/crates/ginkgo_upstream/src/auth/platform/android_vault.rs":
        "7e0706b3a90d9f09753778a2473e84f371fd48aac1efa74b2c556d7c6f169edc",
    "rust/crates/ginkgo_upstream/src/auth/platform/keyring_vault.rs":
        "e4f3dc77f602e71cee0c318442f1f4ea4ba3f68de4f27e320db1498aaacff63b",
    "rust/crates/ginkgo_upstream/src/auth/platform/mod.rs":
        "62af900eb989fc5779cd935b135a99ad475b1eb7df688d333b9f31befe2e3692",
    "rust/crates/ginkgo_upstream/src/auth/redirect.rs":
        "23b89d3d59b89036478d4626730b80163bc81d28c274b75c44000c13ec9178e9",
    "rust/crates/ginkgo_upstream/src/auth/session.rs":
        "0e0150c00d1861a6b16f42c49eeefe414237c051f207a67f5d406e22424dcefa",
    "rust/crates/ginkgo_upstream/src/auth/session/automatic_route.rs":
        "999c7225c3916499e25e5e51d51e42c53cdb0695a78b7906d76b45327943b0e6",
    "rust/crates/ginkgo_upstream/src/auth/tests.rs":
        "9eb0e9c1ad30e5c635f2d2087ced05a180c7f5cbc21d1c3226f84b8553806ec5",
    "rust/crates/ginkgo_upstream/src/auth/uc.rs":
        "79a2dfe201480c0163c8a41711d8910f0147e36b0d7949f54b3c42ef90ed5504",
    "rust/crates/ginkgo_upstream/src/foundation/cookie.rs":
        "2a5a3e171776ef2b092a195d83c1bd8d00da389aaa84df41a1ebe4e7ea786862",
    "rust/crates/ginkgo_upstream/src/foundation/http.rs":
        "3a2387db17d8cbe32e6a69e23c9b342d9afdcd327a3918b1a88eab808cc27d91",
    "rust/crates/ginkgo_upstream/src/foundation/webvpn.rs":
        "444fc2ce28c2bc45d7406bb72dfcf1b0f35ab830b28c78c0b2fc86a778b896ce",
    "rust/crates/ginkgo_upstream/src/services/session_service.rs":
        "36d3d10d43bc81d43c09379f7f99dea2d95bbf447eb329de0b836ec735d9113a",
    "rust/crates/ginkgo_upstream/src/services/session_service/gateway.rs":
        "2a08a89f2acb54ffaea6c85a2cd6de13419ba3068cb977349bb7f58ab2c905d6",
    "rust/crates/ginkgo_upstream/src/services/session_service/session_source.rs":
        "3d423fade21a9688e5e3d5307181f8c0d62ab6c1bc8f39cba4c1e78b25b7e55d",
    "rust/crates/ginkgo_upstream/src/services/tests/automatic_route.rs":
        "5c5de9b5f152d0a750cda890d71fdca3897d42cc1ddf8022186975d89cf90b9e",
    "rust/crates/ginkgo_upstream/src/services/tests/session.rs":
        "b968e4ae27858a0fc0b8f18a6301caf03f045b08ff8dee11e0e34f01d34212ab",
    "rust/crates/ginkgo_upstream/src/services/tests/session_lifecycle.rs":
        "308f64431ef92c572149621ec5eaa496f87adabc3c9b84f1d5c740ddad06fbb5",
    "rust/crates/ginkgo_upstream/src/services/tests/session_protocol.rs":
        "727606ce46edd2b38c361c4fb686bcbcbadb5df290adb75e37c8a8a48b67e2f8",
    "rust/crates/ginkgo_upstream/tests/transport_loopback.rs":
        "2233cd78cabadc5c09bf59c3bcdd3064fd626c6b6b644ea97c56950f58a81ee5",
    "scripts/check-session-regressions.py":
        "4fc20399295f273d58dba0045b385227332acd27b8e9f39e82b4729139b1a842",
}
APPROVAL_RECORD = "docs/_audit/2026-12-11-rust-flutter-decoupling-and-network-hardening.md"


class Freeze(TypedDict):
    schema: int
    baseline_commit: str
    baseline_tag: str
    patterns: list[str]
    files: dict[str, str]
    authorized_revisions: dict[str, str]


def validate_manifest(value: object) -> Freeze:
    """Validate the fixed baseline and reject empty or unsafe scopes."""
    if not isinstance(value, dict):
        raise TypeError("invalid freeze manifest")
    if (
        value.get("schema") != 1
        or value.get("baseline_commit") != BASELINE
        or value.get("baseline_tag") != TAG
    ):
        raise ValueError("frozen baseline changed; explicit user approval required")
    patterns, files = value.get("patterns"), value.get("files")
    if (
        not isinstance(patterns, list)
        or not patterns
        or not isinstance(files, dict)
        or not files
    ):
        raise ValueError("freeze patterns/files must not be empty")
    for path in [*patterns, *files]:
        if (
            not isinstance(path, str)
            or not path
            or Path(path).is_absolute()
            or ".." in Path(path).parts
        ):
            raise ValueError("unsafe freeze path")
    for digest in files.values():
        if not isinstance(digest, str) or not re.fullmatch(r"[0-9a-f]{64}", digest):
            raise ValueError("invalid freeze digest")
    revisions = value.get("authorized_revisions", {})
    if not isinstance(revisions, dict):
        raise ValueError("invalid authorized revisions")
    for path, digest in revisions.items():
        if path not in files or APPROVED_REVISIONS.get(path) != digest:
            raise ValueError("unapproved frozen revision")
    if revisions and value.get("authorization_record") != APPROVAL_RECORD:
        raise ValueError("missing authorization evidence")
    return Freeze(
        schema=1,
        baseline_commit=BASELINE,
        baseline_tag=TAG,
        patterns=patterns,
        files=files,
        authorized_revisions=revisions,
    )


def check(root: Path, frozen: Freeze) -> list[str]:
    """Compare bytes and membership, including newly added source files."""
    current: dict[str, Path] = {}
    errors: list[str] = []
    root = root.resolve()
    for pattern in frozen["patterns"]:
        for path in root.glob(pattern):
            if path.is_file() or path.is_symlink():
                current[path.relative_to(root).as_posix()] = path
    for name in sorted(current.keys() | frozen["files"].keys()):
        path = current.get(name)
        if path is None:
            errors.append(f"deleted or outside frozen scope: {name}")
        elif not path.resolve().is_relative_to(root) or any(
            part.is_symlink() for part in (path, *path.parents) if part != root
        ):
            errors.append(f"symlink not allowed: {name}")
        elif name not in frozen["files"]:
            errors.append(f"added: {name}")
        elif hashlib.sha256(path.read_bytes()).hexdigest() != frozen["authorized_revisions"].get(
            name, frozen["files"][name]
        ):
            errors.append(f"changed: {name}")
    return errors


def main() -> None:
    """Fail closed without offering an automatic refresh or bypass flag."""
    try:
        frozen = validate_manifest(json.loads((ROOT / MANIFEST).read_text()))
        errors = check(ROOT, frozen)
        if frozen["authorized_revisions"] and not (ROOT / APPROVAL_RECORD).is_file():
            errors.append("authorization record is missing")
        if errors:
            raise ValueError("\n".join(errors))
    except (OSError, ValueError, TypeError) as error:
        raise SystemExit(
            f"Network freeze FAILED: {error}\n"
            "Read docs/NETWORK-FREEZE.md; do not refresh hashes without explicit "
            "user authorization."
        ) from error
    print(f"Network freeze verified: {TAG}, {len(frozen['files'])} protected files, "
          f"{len(frozen['authorized_revisions'])} explicitly authorized revision(s)")


if __name__ == "__main__":
    main()
