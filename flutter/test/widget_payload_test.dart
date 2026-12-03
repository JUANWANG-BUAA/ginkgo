import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/widget_payload.dart';

void main() {
  test('buildTodayWidgetPayloadJson emits v2 payload with days array', () {
    const today = TodayResponse(
      date: '2026-12-02',
      courses: [
        TodayCourse(
          name: '软件体系结构',
          time: '08:00–09:35',
          place: '新主楼 G201',
        ),
      ],
      fetchedAt: '2026-12-02T07:30:00+08:00',
      failure: null,
    );

    final raw = buildTodayWidgetPayloadJson(today);
    expect(raw, isNotNull);
    final decoded = jsonDecode(raw!) as Map<String, dynamic>;
    expect(decoded['version'], 2);
    expect(decoded['date'], '2026-12-02');
    final days = decoded['days'] as List<dynamic>;
    expect(days, hasLength(1));
    expect((days.first as Map<String, dynamic>)['date'], '2026-12-02');
    expect(
      ((days.first as Map<String, dynamic>)['courses'] as List<dynamic>)
          .first['name'],
      '软件体系结构',
    );
  });

  test('buildScheduleWeekWidgetPayloadJson produces 7 sorted daily entries', () {
    const schedule = ScheduleResponse(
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
          id: 'c2',
          name: '操作系统',
          day: 2,
          startSection: 6,
          endSection: 7,
          startTime: '14:00',
          endTime: '15:35',
          place: '沙河 J3-102',
        ),
        ScheduleCourse(
          id: 'c1',
          name: '高等数学',
          day: 2,
          startSection: 1,
          endSection: 2,
          place: '新主楼 F105',
        ),
      ],
      exams: [],
      fetchedAt: '2026-12-01T12:00:00+08:00',
      failure: null,
    );

    final raw = buildScheduleWeekWidgetPayloadJson(schedule);
    expect(raw, isNotNull);
    final decoded = jsonDecode(raw!) as Map<String, dynamic>;
    expect(decoded['version'], 2);
    final days = decoded['days'] as List<dynamic>;
    expect(days, hasLength(7));
    expect((days[0] as Map<String, dynamic>)['date'], '2026-11-30');
    expect((days[1] as Map<String, dynamic>)['date'], '2026-12-01');
    final tuesday =
        (days[1] as Map<String, dynamic>)['courses'] as List<dynamic>;
    expect(tuesday, hasLength(2));
    expect(tuesday[0]['name'], '高等数学');
    expect(tuesday[0]['time'], '08:00–09:35');
    expect(tuesday[1]['name'], '操作系统');
    expect(tuesday[1]['time'], '14:00–15:35');
    expect((days[6] as Map<String, dynamic>)['date'], '2026-12-06');
  });

  test('buildScheduleWeekWidgetPayloadJson returns null on failure', () {
    const failed = ScheduleResponse(
      termId: '20261',
      weekNumber: 1,
      terms: [],
      weeks: [],
      courses: [],
      exams: [],
      failure: FailureCode.serviceUnavailable,
    );
    expect(buildScheduleWeekWidgetPayloadJson(failed), isNull);
  });
}
