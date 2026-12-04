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
    "rust/crates/ginkgo_flutter_bridge/src/api/live/session.rs":
        "d6a3f3d4cded351c17d5e8c176c80acec44a9b45e215173438c334aae157cb06",
    "rust/crates/ginkgo_upstream/src/adapters/reqwest_transport.rs":
        "be968648caa9a8d0c90953564efa86be2470596de0c3161d1c4c045875928cf8",
    "rust/crates/ginkgo_upstream/src/adapters/reqwest_transport/lifecycle_tests.rs":
        "208bccccc926b8ca8208672d499a7a5949c4ce1fc575f79b17e632e7f893f5f8",
    "rust/crates/ginkgo_upstream/src/auth/cas.rs":
        "65c3980369587f041114f790c9372a548daba2337e15bfccf3c8b885e930bd45",
    "rust/crates/ginkgo_upstream/src/auth/login.rs":
        "164fc7014526e41ea24c820983eec1eb20ed70271d12d16e29f1a96c05458392",
    "rust/crates/ginkgo_upstream/src/auth/mod.rs":
        "a8ae11031112c40c97ab5bf6a4884a5b212d7964e52bc1a6696a05e52ad63623",
    "rust/crates/ginkgo_upstream/src/auth/platform/keyring_vault.rs":
        "04afcd53b34fcbc21e81ff9a6c986d243ac23bbae79fc2bd2a29d6895f8b4e4c",
    "rust/crates/ginkgo_upstream/src/auth/redirect.rs":
        "e76eb291832844ecbdcb960361efdaced6b157c86a67a7a18ef4dfab47a0c241",
    "rust/crates/ginkgo_upstream/src/auth/session.rs":
        "cccbd046c58284b7e77c35352c203987806ded80c8b9cdbb4462c12c57283a69",
    "rust/crates/ginkgo_upstream/src/auth/session/automatic_route.rs":
        "c20fe63532edb623985f1f092b7bc92812ce2a8c2779f17ae06b0b9ca9588308",
    "rust/crates/ginkgo_upstream/src/auth/tests.rs":
        "85ad17216171a66ca5206d44f7a5a6d5c0b9b1964094b92db6275e29dc7d1658",
    "rust/crates/ginkgo_upstream/src/auth/uc.rs":
        "79a2dfe201480c0163c8a41711d8910f0147e36b0d7949f54b3c42ef90ed5504",
    "rust/crates/ginkgo_upstream/src/foundation/cookie.rs":
        "95db919d42f652115bb3ba66caad48ae1bf0476b01d89d83167b2405528f758f",
    "rust/crates/ginkgo_upstream/src/foundation/webvpn.rs":
        "f26cf10848cbba574318032785748a46a5bbb35091ccb49de70cd207b5c9fca3",
    "rust/crates/ginkgo_upstream/src/services/session_service.rs":
        "0bec69530e8f9447b503095fecc90e8b3b31a38b98b32b1d7959690c6454bf94",
    "rust/crates/ginkgo_upstream/src/services/session_service/gateway.rs":
        "3a6e776df66303f5f70c6fc6fdfdf5346521cca9527f368600873081b192d552",
    "rust/crates/ginkgo_upstream/src/services/session_service/session_source.rs":
        "f356c620fce9e31856b323d00d1c769492e6643c2c0bb97b2418be4964cc2f37",
    "rust/crates/ginkgo_upstream/src/services/tests/automatic_route.rs":
        "c1f74a4fca1315704e08ff35e125328218909ca6438615aef0fe756f54565e55",
    "rust/crates/ginkgo_upstream/src/services/tests/session.rs":
        "8e07170995a509aa68172003f5c98798e21f4b401e949c437423b9c67525e333",
    "scripts/check-session-regressions.py":
        "da08d64c6a8f6b6513e450fedba5297aaa9d006a8cb9cbb492b727b1effa5da2",
}
APPROVAL_RECORD = "docs/_audit/2026-11-03-background-reminders-and-recovery.md"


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
