import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/bykc.dart';
import 'package:ginkgo_mirror/application/bykc_rules.dart';
import 'package:ginkgo_mirror/application/contracts.dart';

void main() {
  test('BykcFilterState encodes and decodes safely with corrupt fallback', () {
    const state = BykcFilterState(
      category: '美育',
      campus: '沙河',
      status: BykcStatusFilter.actionable,
      signMode: BykcSignFilter.selfSignOnly,
    );
    expect(state.activeFilterCount, 4);
    final decoded = BykcFilterState.decode(state.encode());
    expect(decoded.category, '美育');
    expect(decoded.campus, '沙河');
    expect(decoded.status, BykcStatusFilter.actionable);
    expect(decoded.signMode, BykcSignFilter.selfSignOnly);

    final fallback = BykcFilterState.decode('{not-json');
    expect(fallback.isDefault, isTrue);
  });

  test('filterBykcCourses filters by status, campus, category, and sign config', () {
    final now = DateTime.utc(2026, 12, 2, 10, 0);
    const selectable = BykcCourse(
      id: 1,
      name: '音乐鉴赏',
      category: '美育',
      details: BykcCourseDetails(
        start: '2026-12-03 14:00:00',
        end: '2026-12-03 16:00:00',
        selectStart: '2026-12-01 09:00:00',
        selectEnd: '2026-12-03 12:00:00',
        capacity: 50,
        enrolled: 20,
        campuses: ['沙河'],
        hasSignConfig: true,
      ),
    );
    const fullCourse = BykcCourse(
      id: 2,
      name: '满员讲座',
      category: '美育',
      details: BykcCourseDetails(
        start: '2026-12-03 14:00:00',
        end: '2026-12-03 16:00:00',
        selectStart: '2026-12-01 09:00:00',
        selectEnd: '2026-12-03 12:00:00',
        capacity: 50,
        enrolled: 50,
        campuses: ['沙河'],
        hasSignConfig: false,
      ),
    );
    const ended = BykcCourse(
      id: 3,
      name: '往期讲座',
      category: '安全健康',
      details: BykcCourseDetails(
        start: '2026-11-30 14:00:00',
        end: '2026-11-30 16:00:00',
        selectEnd: '2026-11-29 12:00:00',
        campuses: ['学院路'],
        hasSignConfig: true,
      ),
    );

    final courses = [selectable, fullCourse, ended];
    final actionable = filterBykcCourses(
      courses,
      filter: const BykcFilterState(
        status: BykcStatusFilter.actionable,
        campus: '沙河',
        signMode: BykcSignFilter.selfSignOnly,
      ),
      query: '',
      nowBeijing: now,
    );
    expect(actionable.map((c) => c.id), [1]);
  });

  test('detectBykcConflicts detects schedule overlap and ignores touching bounds', () {
    const schedule = ScheduleResponse(
      termId: '20261',
      weekNumber: 14,
      terms: [],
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
          id: 'c1',
          name: '软件体系结构',
          day: 3, // 2026-12-02
          startSection: 6,
          endSection: 7,
          startTime: '14:00',
          endTime: '15:35',
        ),
      ],
      exams: [],
    );

    const overlapping = BykcCourse(
      id: 10,
      name: '博雅重叠',
      details: BykcCourseDetails(
        start: '2026-12-02 15:00:00',
        end: '2026-12-02 17:00:00',
      ),
    );
    const touching = BykcCourse(
      id: 11,
      name: '博雅相切',
      details: BykcCourseDetails(
        start: '2026-12-02 15:35:00',
        end: '2026-12-02 17:00:00',
      ),
    );

    final conflicts1 = detectBykcConflicts(overlapping, schedule: schedule);
    expect(conflicts1, hasLength(1));
    expect(conflicts1.first.title, '软件体系结构');

    final conflicts2 = detectBykcConflicts(touching, schedule: schedule);
    expect(conflicts2, isEmpty);
  });

  test('bykcSelectReminderTime schedules 5 minutes before upcoming selectStart', () {
    final now = DateTime.utc(2026, 12, 2, 10, 0);
    const upcoming = BykcCourse(
      id: 12,
      name: '即将开抢',
      details: BykcCourseDetails(selectStart: '2026-12-02 12:00:00'),
    );
    const started = BykcCourse(
      id: 13,
      name: '已开抢',
      details: BykcCourseDetails(selectStart: '2026-12-02 09:00:00'),
    );
    expect(
      bykcSelectReminderTime(upcoming, nowBeijing: now),
      DateTime.utc(2026, 12, 2, 11, 55),
    );
    expect(bykcSelectReminderTime(started, nowBeijing: now), isNull);
  });
}
