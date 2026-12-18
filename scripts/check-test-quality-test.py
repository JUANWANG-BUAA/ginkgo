#!/usr/bin/env python3
"""Unit self-tests for scripts/check-test-quality.py."""
from __future__ import annotations

import importlib.util
import tempfile
import unittest
from pathlib import Path

spec = importlib.util.spec_from_file_location(
    'check_test_quality', Path(__file__).with_name('check-test-quality.py')
)
module = importlib.util.module_from_spec(spec)
assert spec and spec.loader
spec.loader.exec_module(module)


class TestQualityGateSelfTest(unittest.TestCase):
    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        (self.root / 'flutter/test').mkdir(parents=True)
        (self.root / 'flutter/integration_test').mkdir(parents=True)
        (self.root / 'rust/crates/demo/src').mkdir(parents=True)
        (self.root / 'flutter/dart_test.yaml').write_text('timeout: 60s\n', encoding='utf-8')

    def test_valid_repository_passes(self) -> None:
        (self.root / 'flutter/test/sample_test.dart').write_text(
            "import 'package:flutter_test/flutter_test.dart';\n"
            "import 'package:ginkgo_mirror/application/contracts.dart';\n"
            "// expect(true, isTrue); in comment is ignored\n"
            "void main() {\n"
            "  test('real check with url', () {\n"
            "    const url = 'https://example.invalid/path';\n"
            "    expect(url, isNotEmpty);\n"
            "  });\n"
            "}\n",
            encoding='utf-8',
        )
        (self.root / 'rust/crates/demo/src/lib.rs').write_text(
            '#[test]\nfn ok() { assert_eq!(2 + 2, 4); }\n',
            encoding='utf-8',
        )
        self.assertEqual(module.check_repository(self.root), [])

    def test_rejects_vacuous_assertions_including_multiline_and_after_url_literal(self) -> None:
        (self.root / 'flutter/test/bad_test.dart').write_text(
            "import 'package:flutter_test/flutter_test.dart';\n"
            "import 'package:ginkgo_mirror/main.dart';\n"
            "void main() {\n"
            "  test('fake', () {\n"
            "    const u = 'https://example.invalid'; expect(true, isTrue);\n"
            "    expect(\n"
            "      false,\n"
            "      isFalse,\n"
            "    );\n"
            "  });\n"
            "}\n",
            encoding='utf-8',
        )
        (self.root / 'rust/crates/demo/src/lib.rs').write_text(
            '#[test]\nfn fake() {\n  assert!(\n    true\n  );\n}\n',
            encoding='utf-8',
        )
        errors = module.check_repository(self.root)
        dart_vacuous = [e for e in errors if 'bad_test.dart' in e and 'vacuous' in e]
        self.assertEqual(len(dart_vacuous), 2)
        self.assertTrue(any('lib.rs' in e and 'vacuous' in e for e in errors))

    def test_rejects_unimported_theater_and_zero_assertion_files(self) -> None:
        (self.root / 'flutter/test/theater_test.dart').write_text(
            "import 'package:flutter_test/flutter_test.dart';\n"
            "void main() { test('const only', () { expect('abc', isNotEmpty); }); }\n",
            encoding='utf-8',
        )
        (self.root / 'flutter/test/empty_test.dart').write_text(
            "import 'package:ginkgo_mirror/main.dart';\n"
            'void main() {}\n',
            encoding='utf-8',
        )
        errors = module.check_repository(self.root)
        self.assertTrue(any('theater_test.dart' in e and 'imports no application module' in e for e in errors))
        self.assertTrue(any('empty_test.dart' in e and 'no expect()' in e for e in errors))

    def test_rejects_bare_skip_deprecated_api_and_multiline_catalog_count(self) -> None:
        (self.root / 'flutter/test/legacy_test.dart').write_text(
            "import 'package:flutter_test/flutter_test.dart';\n"
            "import 'package:ginkgo_mirror/workspace/workspace_catalog.dart';\n"
            "void main() {\n"
            "  testWidgets('old', (tester) async {\n"
            "    tester.platformDispatcher.textScaleFactorTestValue = 2;\n"
            "    expect(\n"
            "      workspaceDestinations,\n"
            "      hasLength(21),\n"
            "    );\n"
            "  }, skip: true);\n"
            "}\n",
            encoding='utf-8',
        )
        errors = module.check_repository(self.root)
        self.assertTrue(any('unconditional `skip: true`' in e for e in errors))
        self.assertTrue(any('deprecated Flutter test API' in e for e in errors))
        self.assertTrue(any('hardcoded workspaceDestinations length' in e for e in errors))

    def test_allows_delegating_integration_wrapper(self) -> None:
        (self.root / 'flutter/integration_test/delegate_test.dart').write_text(
            "import '../test/real_test.dart' as real;\n"
            'void main() { real.main(); }\n',
            encoding='utf-8',
        )
        self.assertEqual(module.check_repository(self.root), [])

    def test_requires_dart_test_yaml(self) -> None:
        (self.root / 'flutter/dart_test.yaml').unlink()
        errors = module.check_repository(self.root)
        self.assertTrue(any('dart_test.yaml' in e for e in errors))


if __name__ == '__main__':
    unittest.main()
