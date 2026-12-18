#!/usr/bin/env python3
"""Aggregate Flutter machine-readable test reports and LCOV coverage (ISO 29119-3).

Consumes:
  - `--json <path>`: NDJSON output from `flutter test --file-reporter json:<path>`
  - `--lcov <path>`: Coverage output from `flutter test --coverage`

Produces:
  - `--junit <path>`: Standard JUnit XML for CI dashboards
  - `--markdown <path>`: Markdown summary suitable for `$GITHUB_STEP_SUMMARY`
  - Standard output concise report
"""
from __future__ import annotations

import argparse
import json
import sys
import xml.etree.ElementTree as ET
from dataclasses import dataclass
from pathlib import Path


@dataclass
class TestRecord:
    test_id: int
    name: str
    suite_path: str
    start_ms: int
    end_ms: int | None = None
    result: str | None = None
    skipped: bool = False
    skip_reason: str | None = None
    error: str | None = None

    @property
    def duration_sec(self) -> float:
        if self.end_ms is None:
            return 0.0
        return max(0, self.end_ms - self.start_ms) / 1000.0

    @property
    def is_failed(self) -> bool:
        if self.skipped:
            return False
        return self.result in {'failure', 'error'} or self.result is None


def normalize_suite_path(raw: str | None) -> str:
    if not raw:
        return 'unknown'
    normalized = raw.replace('\\', '/')
    for marker in ('/flutter/test/', '/flutter/integration_test/', '/test/', '/integration_test/'):
        idx = normalized.rfind(marker)
        if idx >= 0:
            suffix = normalized[idx + 1:]
            if suffix.startswith('flutter/'):
                return suffix[len('flutter/'):]
            return suffix
    return normalized


def parse_flutter_json(text: str) -> dict:
    suites: dict[int, str] = {}
    tests: dict[int, TestRecord] = {}
    for line in text.splitlines():
        line = line.strip()
        if not line or not line.startswith('{'):
            continue
        try:
            event = json.loads(line)
        except json.JSONDecodeError:
            continue
        kind = event.get('type')
        if kind == 'suite':
            suite = event.get('suite') or {}
            suites[suite['id']] = normalize_suite_path(suite.get('path'))
        elif kind == 'testStart':
            t = event.get('test') or {}
            tid = t['id']
            meta = t.get('metadata') or {}
            tests[tid] = TestRecord(
                test_id=tid,
                name=t.get('name', ''),
                suite_path=suites.get(t.get('suiteID', -1), 'unknown'),
                start_ms=int(event.get('time', 0)),
                skipped=bool(meta.get('skip')),
                skip_reason=meta.get('skipReason'),
            )
        elif kind == 'error':
            tid = event.get('testID')
            if tid in tests:
                msg = str(event.get('error', '')).strip()
                if msg:
                    tests[tid].error = (
                        f'{tests[tid].error}\n{msg}' if tests[tid].error else msg
                    )
        elif kind == 'testDone':
            tid = event.get('testID')
            if tid not in tests:
                continue
            # Successful suite-load pseudo-tests emit `hidden: true` and are dropped;
            # suite compile/load failures emit `hidden: false, result: "error"` and stay visible.
            if event.get('hidden') and event.get('result') == 'success':
                tests.pop(tid, None)
                continue
            rec = tests[tid]
            rec.end_ms = int(event.get('time', rec.start_ms))
            rec.result = event.get('result')
            if event.get('skipped'):
                rec.skipped = True

    records = list(tests.values())
    passed = [r for r in records if not r.skipped and r.result == 'success']
    failed = [r for r in records if r.is_failed]
    skipped = [r for r in records if r.skipped]
    slowest = sorted(
        [r for r in records if not r.skipped],
        key=lambda r: r.duration_sec,
        reverse=True,
    )[:10]
    return {
        'records': records,
        'passed': len(passed),
        'failed': len(failed),
        'skipped': len(skipped),
        'total': len(records),
        'skipped_records': skipped,
        'failed_records': failed,
        'slowest': slowest,
    }


def write_junit(summary: dict, output_path: Path) -> None:
    records: list[TestRecord] = summary['records']
    total_time = sum(r.duration_sec for r in records)
    suite = ET.Element(
        'testsuite',
        {
            'name': 'ginkgo_flutter_tests',
            'tests': str(summary['total']),
            'failures': str(summary['failed']),
            'skipped': str(summary['skipped']),
            'time': f'{total_time:.3f}',
        },
    )
    for rec in records:
        case = ET.SubElement(
            suite,
            'testcase',
            {
                'classname': rec.suite_path,
                'name': rec.name,
                'time': f'{rec.duration_sec:.3f}',
            },
        )
        if rec.skipped:
            attrs = {'message': rec.skip_reason} if rec.skip_reason else {}
            ET.SubElement(case, 'skipped', attrs)
        elif rec.is_failed:
            msg = rec.result if rec.result is not None else 'incomplete'
            failure = ET.SubElement(case, 'failure', {'message': msg})
            failure.text = rec.error or 'test did not finish before runner exited'
    output_path.parent.mkdir(parents=True, exist_ok=True)
    tree = ET.ElementTree(suite)
    ET.indent(tree, space='  ')
    tree.write(output_path, encoding='utf-8', xml_declaration=True)


def _layer_from_lcov_path(file_path: str) -> str | None:
    normalized = file_path.replace('\\', '/')
    if '/src/rust/' in normalized or normalized.startswith('lib/src/rust/'):
        return None
    for marker in ('/flutter/lib/', '/lib/'):
        idx = normalized.rfind(marker)
        if idx >= 0:
            rel = normalized[idx + len(marker):]
            return rel.split('/', 1)[0] if '/' in rel else 'root'
    if normalized.startswith('lib/'):
        rel = normalized[4:]
        return rel.split('/', 1)[0] if '/' in rel else 'root'
    return normalized.split('/', 1)[0] if '/' in normalized else 'root'


def parse_lcov(text: str) -> dict:
    layers: dict[str, list[int]] = {}
    total_hit = 0
    total_found = 0
    current_layer: str | None = None

    for raw in text.splitlines():
        line = raw.strip()
        if line.startswith('SF:'):
            current_layer = _layer_from_lcov_path(line[3:])
            if current_layer is not None:
                layers.setdefault(current_layer, [0, 0])
        elif line == 'end_of_record':
            current_layer = None
        elif current_layer and line.startswith('DA:'):
            parts = line[3:].split(',')
            if len(parts) >= 2:
                try:
                    hits = int(parts[1])
                except ValueError:
                    continue
                layers[current_layer][1] += 1
                total_found += 1
                if hits > 0:
                    layers[current_layer][0] += 1
                    total_hit += 1

    layer_rows = []
    for layer in sorted(layers):
        hit, found = layers[layer]
        pct = (100.0 * hit / found) if found else 0.0
        layer_rows.append({'layer': layer, 'hit': hit, 'found': found, 'pct': pct})

    overall_pct = (100.0 * total_hit / total_found) if total_found else 0.0
    return {
        'layers': layer_rows,
        'hit': total_hit,
        'found': total_found,
        'pct': overall_pct,
    }


def _md_cell(value: str) -> str:
    return value.replace('|', '\\|').replace('\n', ' ')


def render_markdown(test_summary: dict | None, cov_summary: dict | None) -> str:
    lines = ['## Ginkgo Flutter Test & Coverage Summary', '']
    if test_summary is not None:
        lines.extend([
            '| Metric | Count |',
            '| --- | ---: |',
            f"| Passed | {test_summary['passed']} |",
            f"| Failed | {test_summary['failed']} |",
            f"| Skipped | {test_summary['skipped']} |",
            f"| Total | {test_summary['total']} |",
            '',
        ])
        if test_summary['failed_records']:
            lines.append('### Failed Tests')
            for rec in test_summary['failed_records']:
                detail = (rec.error or 'incomplete / aborted').splitlines()[0][:180]
                lines.append(f'- `{rec.suite_path}` — {_md_cell(rec.name)}: `{_md_cell(detail)}`')
            lines.append('')
        if test_summary['skipped_records']:
            lines.append('### Skipped Tests')
            for rec in test_summary['skipped_records']:
                reason = rec.skip_reason or 'no reason recorded'
                lines.append(f'- `{rec.suite_path}` — {_md_cell(rec.name)} ({_md_cell(reason)})')
            lines.append('')
        if test_summary['slowest']:
            lines.extend([
                '### Top Slowest Tests',
                '| Duration (s) | Suite | Test |',
                '| ---: | --- | --- |',
            ])
            for rec in test_summary['slowest']:
                lines.append(
                    f"| {rec.duration_sec:.2f} | `{_md_cell(rec.suite_path)}` | {_md_cell(rec.name)} |"
                )
            lines.append('')

    if cov_summary is not None:
        lines.extend([
            '### Line Coverage (Excluding Generated FRB Bindings)',
            '',
            '| Layer | Covered | Total | Coverage |',
            '| --- | ---: | ---: | ---: |',
        ])
        for row in cov_summary['layers']:
            lines.append(
                f"| `{row['layer']}` | {row['hit']} | {row['found']} | {row['pct']:.1f}% |"
            )
        lines.append(
            f"| **Total** | **{cov_summary['hit']}** | **{cov_summary['found']}** | **{cov_summary['pct']:.1f}%** |"
        )
        lines.append('')

    return '\n'.join(lines)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--json', type=Path, help='Flutter JSON test reporter log')
    parser.add_argument('--lcov', type=Path, help='Flutter lcov.info path')
    parser.add_argument('--junit', type=Path, help='Output JUnit XML path')
    parser.add_argument('--markdown', type=Path, help='Output Markdown summary path')
    parser.add_argument(
        '--report-only',
        action='store_true',
        help='Always emit reports and exit 0 so callers preserve their own test exit status',
    )
    parser.add_argument(
        '--min-coverage',
        type=float,
        default=None,
        help='Fail if overall non-generated Dart line coverage falls below threshold',
    )
    args = parser.parse_args()

    test_summary = (
        parse_flutter_json(args.json.read_text(encoding='utf-8'))
        if args.json and args.json.is_file()
        else None
    )
    cov_summary = (
        parse_lcov(args.lcov.read_text(encoding='utf-8'))
        if args.lcov and args.lcov.is_file()
        else None
    )

    if test_summary is not None and args.junit:
        write_junit(test_summary, args.junit)

    md = render_markdown(test_summary, cov_summary)
    if args.markdown:
        args.markdown.parent.mkdir(parents=True, exist_ok=True)
        args.markdown.write_text(md, encoding='utf-8')
    print(md)

    if args.report_only:
        return
    if test_summary is not None and test_summary['failed'] > 0:
        raise SystemExit(1)
    if (
        cov_summary is not None
        and args.min_coverage is not None
        and cov_summary['pct'] < args.min_coverage
    ):
        print(
            f"Coverage {cov_summary['pct']:.1f}% below threshold {args.min_coverage:.1f}%",
            file=sys.stderr,
        )
        raise SystemExit(1)


if __name__ == '__main__':
    main()
