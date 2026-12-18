#!/usr/bin/env python3
"""Unit self-tests for scripts/check-ui-language.py."""
from __future__ import annotations

import importlib.util
import io
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path

spec = importlib.util.spec_from_file_location(
    'check_ui_language', Path(__file__).with_name('check-ui-language.py')
)
module = importlib.util.module_from_spec(spec)
assert spec and spec.loader
spec.loader.exec_module(module)


class UiLanguageGateSelfTest(unittest.TestCase):
    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.orig_lib = module.LIB
        self.orig_features = module.FEATURES
        module.LIB = Path(self.temp.name) / 'flutter/lib'
        module.FEATURES = module.LIB / 'features'
        (module.LIB / 'workspace').mkdir(parents=True)
        (module.FEATURES / 'sample').mkdir(parents=True)
        self.addCleanup(setattr, module, 'LIB', self.orig_lib)
        self.addCleanup(setattr, module, 'FEATURES', self.orig_features)
        self._write_valid_catalog()

    def _write_valid_catalog(self) -> None:
        (module.LIB / 'workspace/workspace_catalog.dart').write_text(
            "const items = [\n"
            "  (id: 'today', mobileTab: 0),\n"
            "  (id: 'schedule', mobileTab: 1),\n"
            "  (id: 'homework', mobileTab: 2),\n"
            "  (id: 'library', mobileTab: 3),\n"
            "  (id: 'more', mobileTab: 4),\n"
            "];\n",
            encoding='utf-8',
        )

    def test_clean_feature_passes(self) -> None:
        (module.FEATURES / 'sample/sample_page.dart').write_text(
            "Widget build() => Column(children: [\n"
            "  SummaryStrip(items: const []),\n"
            "  GinkgoBadge(label: '正常', icon: CupertinoIcons.check_mark),\n"
            "  AppleSection(footer: const Text('短口径说明'), children: const []),\n"
            "]);\n",
            encoding='utf-8',
        )
        with redirect_stdout(io.StringIO()):
            module.main()

    def test_rejects_card_refresh_badge_without_icon_long_footer_and_missing_summary(
        self,
    ) -> None:
        long_text = (
            '这是一段故意超过七十二个字符的卡片底部长散文说明文字，'
            '用于验证交互语言门禁是否能够准确拦截卡片底部散文堆砌的回归情况，'
            '并要求把长说明收敛到详情页或单行口径行里展示给用户阅读。'
        )
        (module.FEATURES / 'sample/bad_page.dart').write_text(
            "Widget build() => Column(children: [\n"
            "  CupertinoButton(onPressed: () {}, child: const Text('刷新列表')),\n"
            "  GinkgoBadge(label: '无图标'),\n"
            f"  AppleSection(footer: const Text('{long_text}'), children: const []),\n"
            "]);\n",
            encoding='utf-8',
        )
        with self.assertRaises(SystemExit) as ctx:
            with redirect_stdout(io.StringIO()):
                module.main()
        msg = str(ctx.exception)
        self.assertIn('refresh_button', msg)
        self.assertIn('badge_without_icon', msg)
        self.assertIn('long_footer', msg)
        self.assertIn('page_without_summary', msg)


if __name__ == '__main__':
    unittest.main()
