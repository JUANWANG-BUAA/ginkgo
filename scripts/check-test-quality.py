#!/usr/bin/env python3
"""Enforce automated test quality and anti-theater standards (ISO/IEC/IEEE 29119-4).

Prevents common test-suite decay patterns from re-entering the repository:
  1. Tautological / vacuous assertions (single- or multi-line).
  2. Flutter unit/widget tests that import zero application code (test theater).
  3. Test files containing zero assertions (unless explicitly delegating `.main()`).
  4. Unconditional `skip: true` silently disabling tests without an environment guard.
  5. Deprecated Flutter test APIs (`textScaleFactorTestValue`, `binding.window`).
  6. Brittle hardcoded `workspaceDestinations` counts (`hasLength(N)`).

Usage:
    python3 scripts/check-test-quality.py
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

DART_VACUOUS = re.compile(
    r'\bexpect\s*\(\s*(?:'
    r'true\s*,\s*(?:isTrue|equals\s*\(\s*true\s*\)|true)'
    r'|false\s*,\s*(?:isFalse|equals\s*\(\s*false\s*\)|false)'
    r'|1\s*,\s*(?:1|equals\s*\(\s*1\s*\))'
    r'|0\s*,\s*(?:0|equals\s*\(\s*0\s*\))'
    r')\s*(?:,|\))',
    re.S,
)

RUST_VACUOUS = re.compile(
    r'\bassert!\s*\(\s*true\s*(?:,|\))'
    r'|\bassert_eq!\s*\(\s*(?:true\s*,\s*true|false\s*,\s*false|1\s*,\s*1|0\s*,\s*0)\s*(?:,|\))',
    re.S,
)

BARE_SKIP_TRUE = re.compile(r'\bskip\s*:\s*true\b')
DEPRECATED_TEST_API = re.compile(
    r'\btextScaleFactorTestValue\b|\b(?:tester\.)?binding\.window\b'
)
HARDCODED_CATALOG_COUNT = re.compile(
    r'\bexpect\s*\(\s*workspaceDestinations\s*,\s*hasLength\s*\(\s*\d+\s*\)',
    re.S,
)
DART_ASSERTION = re.compile(r'\bexpect(?:Later|Sync)?\s*\(')
DART_DELEGATE_MAIN = re.compile(r'\b\w+\.main\s*\(\s*\)')
APP_OR_LOCAL_IMPORT = re.compile(
    r"^\s*import\s+['\"](?:package:ginkgo_mirror/[^'\"]+|(?!package:|dart:)[^'\"]+\.dart)['\"]",
    re.M,
)

# Matches string literals (so `https://...` or `/*` inside strings is preserved)
# alongside line and block comments (which are stripped while preserving newlines).
_TOKEN_RE = re.compile(
    r"'''(?:\\.|[^\\])*?'''"
    r'|"""(?:\\.|[^\\])*?"""'
    r"|'(?:\\.|[^'\\\n])*'"
    r'|"(?:\\.|[^"\\\n])*"'
    r'|//[^\n]*'
    r'|/\*.*?\*/',
    re.S,
)


def strip_c_style_comments(text: str) -> str:
    """Remove `/* ... */` and `// ...` comments without corrupting string literals."""
    def _replace(match: re.Match[str]) -> str:
        token = match.group(0)
        if token.startswith('//'):
            return ''
        if token.startswith('/*'):
            return '\n' * token.count('\n')
        return token

    return _TOKEN_RE.sub(_replace, text)


def _line_of(code: str, pos: int) -> int:
    return code.count('\n', 0, pos) + 1


def _snippet(text: str) -> str:
    return ' '.join(text.split())


def check_dart_file(path: Path, relative: str, *, require_app_import: bool) -> list[str]:
    errors: list[str] = []
    raw = path.read_text(encoding='utf-8')
    code = strip_c_style_comments(raw)

    if require_app_import and not APP_OR_LOCAL_IMPORT.search(code):
        errors.append(
            f'{relative}: test file imports no application module (`package:ginkgo_mirror/`)'
        )

    if not DART_ASSERTION.search(code) and not DART_DELEGATE_MAIN.search(code):
        errors.append(
            f'{relative}: test file contains no expect()/expectLater() assertions'
        )

    for match in DART_VACUOUS.finditer(code):
        line_no = _line_of(code, match.start())
        errors.append(
            f'{relative}:{line_no}: vacuous/tautological assertion ({_snippet(match.group(0))})'
        )
    for match in BARE_SKIP_TRUE.finditer(code):
        line_no = _line_of(code, match.start())
        errors.append(
            f'{relative}:{line_no}: unconditional `skip: true`; guard with an environment condition and reason'
        )
    for match in DEPRECATED_TEST_API.finditer(code):
        line_no = _line_of(code, match.start())
        errors.append(
            f'{relative}:{line_no}: deprecated Flutter test API; use AppPreferences/MediaQuery TextScaler or tester.view'
        )
    for match in HARDCODED_CATALOG_COUNT.finditer(code):
        line_no = _line_of(code, match.start())
        errors.append(
            f'{relative}:{line_no}: brittle hardcoded workspaceDestinations length; assert uniqueness and anchor IDs instead'
        )

    return errors


def check_rust_file(path: Path, relative: str) -> list[str]:
    errors: list[str] = []
    raw = path.read_text(encoding='utf-8')
    code = strip_c_style_comments(raw)
    for match in RUST_VACUOUS.finditer(code):
        line_no = _line_of(code, match.start())
        errors.append(
            f'{relative}:{line_no}: vacuous/tautological Rust assertion ({_snippet(match.group(0))})'
        )
    return errors


def check_repository(root: Path) -> list[str]:
    errors: list[str] = []
    dart_test_yaml = root / 'flutter' / 'dart_test.yaml'
    if not dart_test_yaml.is_file():
        errors.append('flutter/dart_test.yaml: missing test taxonomy and timeout configuration')

    flutter_test_dir = root / 'flutter' / 'test'
    if flutter_test_dir.is_dir():
        for path in sorted(flutter_test_dir.rglob('*_test.dart')):
            relative = path.relative_to(root).as_posix()
            errors.extend(check_dart_file(path, relative, require_app_import=True))

    integration_dir = root / 'flutter' / 'integration_test'
    if integration_dir.is_dir():
        for path in sorted(integration_dir.rglob('*_test.dart')):
            relative = path.relative_to(root).as_posix()
            errors.extend(check_dart_file(path, relative, require_app_import=False))

    rust_crates = root / 'rust' / 'crates'
    if rust_crates.is_dir():
        for path in sorted(rust_crates.rglob('*.rs')):
            if path.name == 'frb_generated.rs':
                continue
            relative = path.relative_to(root).as_posix()
            errors.extend(check_rust_file(path, relative))

    return errors


def main() -> None:
    errors = check_repository(ROOT)
    if errors:
        print('Test quality gate failed:', file=sys.stderr)
        for error in errors:
            print(f'  - {error}', file=sys.stderr)
        raise SystemExit(1)
    print('Test quality gate passed (0 vacuous/unimported/deprecated test defects).')


if __name__ == '__main__':
    main()
