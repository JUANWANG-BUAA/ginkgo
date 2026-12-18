#!/usr/bin/env python3
"""Unit self-tests for scripts/check-design-tokens.py."""
from __future__ import annotations

import importlib.util
import tempfile
import unittest
from pathlib import Path

spec = importlib.util.spec_from_file_location(
    'check_design_tokens', Path(__file__).with_name('check-design-tokens.py')
)
module = importlib.util.module_from_spec(spec)
assert spec and spec.loader
spec.loader.exec_module(module)


class DesignTokensGateSelfTest(unittest.TestCase):
    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.orig_lib = module.LIB
        module.LIB = Path(self.temp.name) / 'flutter/lib'
        module.LIB.mkdir(parents=True)
        self.addCleanup(setattr, module, 'LIB', self.orig_lib)

    def test_ignores_comments_and_exempt_prefixes(self) -> None:
        (module.LIB / 'design').mkdir()
        (module.LIB / 'src').mkdir()
        (module.LIB / 'features').mkdir()
        (module.LIB / 'design/tokens.dart').write_text(
            'const s = TextStyle(fontSize: 15);\n', encoding='utf-8'
        )
        (module.LIB / 'src/gen.dart').write_text(
            'const b = SizedBox(height: 12);\n', encoding='utf-8'
        )
        (module.LIB / 'features/clean.dart').write_text(
            '// EdgeInsets.all(16)\n'
            '/* BorderRadius.circular(8) fontSize: 16, */\n'
            'const w = SizedBox(height: GinkgoSpacing.md);\n',
            encoding='utf-8',
        )
        self.assertEqual(
            module.scan(),
            {'font_size': 0, 'edge_insets': 0, 'sized_box': 0, 'border_radius': 0},
        )
        self.assertEqual(module.legacy_font_sizes(), [])

    def test_detects_hardcoded_literals_and_legacy_15_16_font_sizes(self) -> None:
        (module.LIB / 'features').mkdir()
        (module.LIB / 'features/bad.dart').write_text(
            'final a = TextStyle(fontSize: 15,);\n'
            'final b = EdgeInsets.all(12);\n'
            'final c = SizedBox(width: 24);\n'
            'final d = BorderRadius.circular(10);\n',
            encoding='utf-8',
        )
        self.assertEqual(
            module.scan(),
            {'font_size': 1, 'edge_insets': 1, 'sized_box': 1, 'border_radius': 1},
        )
        self.assertEqual(module.legacy_font_sizes(), ['features/bad.dart:1'])


if __name__ == '__main__':
    unittest.main()
