#!/usr/bin/env python3
"""Unit self-tests for scripts/summarize-test-report.py."""
from __future__ import annotations

import importlib.util
import json
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path

spec = importlib.util.spec_from_file_location(
    'summarize_test_report', Path(__file__).with_name('summarize-test-report.py')
)
module = importlib.util.module_from_spec(spec)
assert spec and spec.loader
sys.modules[spec.name] = module
spec.loader.exec_module(module)


class SummarizeTestReportSelfTest(unittest.TestCase):
    def test_parses_flutter_json_compile_errors_incomplete_tests_and_emits_junit(self) -> None:
        events = [
            {'type': 'suite', 'suite': {'id': 1, 'path': '/Users/synthetic/repo/flutter/test/sample_test.dart'}},
            {'type': 'testStart', 'time': 10, 'test': {'id': 2, 'suiteID': 1, 'name': 'loading test/sample_test.dart'}},
            {'type': 'testDone', 'time': 20, 'testID': 2, 'result': 'success', 'hidden': True},
            {'type': 'testStart', 'time': 25, 'test': {'id': 6, 'suiteID': 1, 'name': 'loading test/broken_test.dart'}},
            {'type': 'error', 'testID': 6, 'error': 'Compilation failed'},
            {'type': 'testDone', 'time': 30, 'testID': 6, 'result': 'error', 'hidden': False},
            {'type': 'testStart', 'time': 100, 'test': {'id': 3, 'suiteID': 1, 'name': 'passes | cleanly'}},
            {'type': 'testDone', 'time': 350, 'testID': 3, 'result': 'success', 'skipped': False},
            {'type': 'testStart', 'time': 360, 'test': {'id': 4, 'suiteID': 1, 'name': 'skipped host bridge', 'metadata': {'skip': True, 'skipReason': 'Requires host bridge'}}},
            {'type': 'testDone', 'time': 365, 'testID': 4, 'result': 'success', 'skipped': True},
            {'type': 'testStart', 'time': 400, 'test': {'id': 5, 'suiteID': 1, 'name': 'fails cleanly'}},
            {'type': 'error', 'testID': 5, 'error': 'Expected: <2>, Actual: <1>'},
            {'type': 'testDone', 'time': 900, 'testID': 5, 'result': 'failure', 'skipped': False},
            {'type': 'testStart', 'time': 910, 'test': {'id': 7, 'suiteID': 1, 'name': 'aborted mid run'}},
        ]
        summary = module.parse_flutter_json('\n'.join(json.dumps(e) for e in events))
        self.assertEqual(summary['passed'], 1)
        self.assertEqual(summary['failed'], 3)
        self.assertEqual(summary['skipped'], 1)
        self.assertEqual(summary['total'], 5)
        self.assertEqual(summary['slowest'][0].name, 'fails cleanly')
        self.assertEqual(summary['slowest'][0].suite_path, 'test/sample_test.dart')

        md = module.render_markdown(summary, None)
        self.assertIn('### Failed Tests', md)
        self.assertIn('Compilation failed', md)
        self.assertIn('passes \\| cleanly', md)

        with tempfile.TemporaryDirectory() as tmp:
            junit_path = Path(tmp) / 'junit.xml'
            module.write_junit(summary, junit_path)
            root = ET.parse(junit_path).getroot()
            self.assertEqual(root.attrib['tests'], '5')
            self.assertEqual(root.attrib['failures'], '3')
            self.assertEqual(root.attrib['skipped'], '1')
            cases = {c.attrib['name']: c for c in root.findall('testcase')}
            self.assertIsNotNone(cases['loading test/broken_test.dart'].find('failure'))
            self.assertIsNotNone(cases['aborted mid run'].find('failure'))
            self.assertIsNotNone(cases['skipped host bridge'].find('skipped'))
            self.assertIn('Expected: <2>', cases['fails cleanly'].find('failure').text)

    def test_parses_lcov_handles_var_lib_prefix_and_excludes_generated_frb_bindings(self) -> None:
        lcov = '\n'.join([
            'SF:/var/lib/build/flutter/lib/src/rust/frb_generated.dart',
            'DA:1,0',
            'DA:2,0',
            'end_of_record',
            'SF:/var/lib/build/flutter/lib/features/notices/notices_page.dart',
            'DA:10,1',
            'DA:11,1',
            'DA:12,0',
            'end_of_record',
            'SF:lib/application/contracts.dart',
            'DA:5,3',
            'end_of_record',
        ])
        cov = module.parse_lcov(lcov)
        self.assertEqual(cov['hit'], 3)
        self.assertEqual(cov['found'], 4)
        self.assertAlmostEqual(cov['pct'], 75.0)
        layers = {row['layer']: row for row in cov['layers']}
        self.assertNotIn('src', layers)
        self.assertEqual(layers['features']['hit'], 2)
        self.assertEqual(layers['features']['found'], 3)
        self.assertEqual(layers['application']['pct'], 100.0)


if __name__ == '__main__':
    unittest.main()
