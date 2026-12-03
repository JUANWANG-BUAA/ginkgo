import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/custom_schedule.dart';
import 'package:ginkgo_mirror/application/schedule_ics.dart';

void main() {
  const sampleSchedule = ScheduleResponse(
    termId: '20261',
    weekNumber: 14,
    terms: [ScheduleTerm(id: '20261', name: '2026 秋', selected: true)],
    weeks: [
      ScheduleWeek(
        number: 14,
        startDate: '2026-11-30',
        endDate: '2026-12-06',
        current: true,
      ),
    ],
    courses: [
      ScheduleCourse(
        id: 'off-1',
        name: '软件体系结构',
        day: 1,
        startSection: 1,
        endSection: 2,
        startTime: '08:00',
        endTime: '09:35',
        place: '新主楼 G201',
        teacher: '张老师',
      ),
      ScheduleCourse(
        id: 'off-2',
        name: '编译原理',
        day: 3,
        startSection: 6,
        endSection: 7,
        place: '沙河 J3-201',
      ),
    ],
    exams: [],
  );

  test('CustomScheduleCourse round-trips, rejects bad entries, and merges cleanly', () {
    const valid = CustomScheduleCourse(
      id: '${kCustomCourseIdPrefix}1',
      name: '课题组例会',
      day: 2,
      startSection: 3,
      endSection: 4,
      startWeek: 10,
      endWeek: 16,
      place: '新主楼 G510',
    );
    const otherWeek = CustomScheduleCourse(
      id: '${kCustomCourseIdPrefix}2',
      name: '短期研讨',
      day: 4,
      startSection: 1,
      endSection: 2,
      startWeek: 1,
      endWeek: 4,
    );
    final decoded = CustomScheduleCourse.decodeList(
      CustomScheduleCourse.encodeList([valid, otherWeek]),
    );
    expect(decoded, hasLength(2));
    expect(CustomScheduleCourse.decodeList('{corrupt'), isEmpty);

    final merged = mergeWithCustomCourses(sampleSchedule.courses, decoded, 14);
    expect(merged.map((c) => c.id), ['off-1', '${kCustomCourseIdPrefix}1', 'off-2']);
    expect(isCustomScheduleCourse(merged[1]), isTrue);
    expect(merged[1].name, '课题组例会（自建）');
  });

  test('buildScheduleIcs supports selective course filtering', () {
    final ics = buildScheduleIcs(
      sampleSchedule,
      includedCourseIds: {'off-2'},
    );
    expect(ics, contains('SUMMARY:编译原理'));
    expect(ics, isNot(contains('SUMMARY:软件体系结构')));
  });

  test('buildWakeUpScheduleJson produces valid 5-line WakeUp format', () {
    final raw = buildWakeUpScheduleJson(
      sampleSchedule,
      includedCourseIds: {'off-1'},
    );
    final lines = raw.split('\n');
    expect(lines, hasLength(5));
    final timeNodes = jsonDecode(lines[1]) as List<dynamic>;
    expect(timeNodes, hasLength(14));
    expect((timeNodes.first as Map<String, dynamic>)['startTime'], '08:00');
    final defs = jsonDecode(lines[3]) as List<dynamic>;
    expect(defs, hasLength(1));
    expect((defs.first as Map<String, dynamic>)['courseName'], '软件体系结构');
    final slots = jsonDecode(lines[4]) as List<dynamic>;
    expect(slots, hasLength(1));
    expect((slots.first as Map<String, dynamic>)['step'], 2);
  });
}
