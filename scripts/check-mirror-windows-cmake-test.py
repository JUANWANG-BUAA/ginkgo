#!/usr/bin/env python3
"""Unit self-tests for scripts/check-mirror-windows-cmake.py."""
from __future__ import annotations

import importlib.util
import tempfile
import unittest
from pathlib import Path

spec = importlib.util.spec_from_file_location(
    'check_mirror_windows_cmake',
    Path(__file__).with_name('check-mirror-windows-cmake.py'),
)
module = importlib.util.module_from_spec(spec)
assert spec and spec.loader
spec.loader.exec_module(module)


class WindowsCmakeGateSelfTest(unittest.TestCase):
    def test_cmake_path_escapes_quotes_and_uses_posix_separators(self) -> None:
        sample = Path('/tmp/path with "quotes"/windows')
        escaped = module.cmake_path(sample)
        self.assertNotIn('\\/', escaped)
        self.assertIn('\\"quotes\\"', escaped)

    def test_missing_rust_workspace_fails_closed(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            fake_plugin = Path(tmp) / 'flutter/rust_builder'
            fake_plugin.mkdir(parents=True)
            with self.assertRaises(RuntimeError) as ctx:
                module.check_plugin(fake_plugin, through_symlink=False)
            self.assertIn('Expected Rust workspace missing', str(ctx.exception))


if __name__ == '__main__':
    unittest.main()
