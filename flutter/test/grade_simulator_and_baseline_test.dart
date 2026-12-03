import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/grade_baseline.dart';
import 'package:ginkgo_mirror/application/grade_simulator.dart';

void main() {
  const sampleCourses = [
    GradeCourse(
      id: '1',
      name: '数据结构',
      credit: 4.0,
      score: '95',
      scoreValue: 95.0,
      courseType: '专业核心必修',
    ),
    GradeCourse(
      id: '2',
      name: '基础体育',
      credit: 1.0,
      score: '80',
      scoreValue: 80.0,
      courseType: '通识必修',
    ),
    GradeCourse(
      id: '3',
      name: '音乐欣赏',
      credit: 2.0,
      score: '通过',
      scoreValue: null,
      courseType: '通识选修',
    ),
    GradeCourse(
      id: '4',
      name: '操作系统',
      credit: 3.0,
      score: '85',
      scoreValue: 85.0,
      courseType: '专业核心必修',
    ),
  ];

  test('applyGradeRulePreset and simulateSelectedGrades skip non-numeric scores', () {
    const preset = GradeRulePreset(
      name: '推免核心',
      includeCourseTypes: ['核心'],
      excludeNameKeywords: ['体育'],
    );
    final applied = applyGradeRulePreset(sampleCourses, preset);
    expect(applied.selectedIds, {'1', '4'});
    expect(applied.reasons['3'], '非百分制数字成绩');

    final sim = simulateSelectedGrades(sampleCourses, applied.selectedIds);
    expect(sim.includedCount, 2);
    expect(sim.nonNumericCount, 1);
    expect(sim.totalCredits, closeTo(7.0, 1e-6));
    expect(sim.weightedAverage, closeTo((95 * 4 + 85 * 3) / 7, 1e-6));
    expect(sim.buaaGpa, isNotNull);
    expect(sim.buaaGpa!, greaterThan(3.5));
  });

  test('GradeRulePreset rejects malformed or unsafe JSON', () {
    expect(GradeRulePreset.parseJson('{invalid'), isNull);
    expect(GradeRulePreset.parseJson('{"version": 2, "name": "x"}'), isNull);
    expect(GradeRulePreset.parseJson('{"version": 1, "name": ""}'), isNull);
    final valid = GradeRulePreset.parseJson(
      '{"version":1,"name":"自定义","excludeNameKeywords":["体育"],"minCredit":2}',
    );
    expect(valid, isNotNull);
    expect(valid!.name, '自定义');
    expect(valid.minCredit, 2.0);
  });

  test('diffGradeResponse stays silent on first baseline and detects new/updated grades', () {
    const firstResp = GradeResponse(
      termId: '20261',
      courses: [
        GradeCourse(id: '1', name: '数据结构', credit: 4.0, score: '95', scoreValue: 95),
      ],
      summary: GradeSummary(courseCount: 1, creditTotal: 4.0),
      fetchedAt: '2026-12-01T10:00:00Z',
    );
    final first = diffGradeResponse(null, firstResp, timestamp: '2026-12-01T10:00:00Z');
    expect(first, isNotNull);
    expect(first!.isFirstBaseline, isTrue);
    expect(first.hasChanges, isFalse);

    const secondResp = GradeResponse(
      termId: '20261',
      courses: [
        GradeCourse(id: '1', name: '数据结构', credit: 4.0, score: '96', scoreValue: 96),
        GradeCourse(id: '2', name: '操作系统', credit: 3.0, score: '88', scoreValue: 88),
      ],
      summary: GradeSummary(courseCount: 2, creditTotal: 7.0),
      fetchedAt: '2026-12-02T10:00:00Z',
    );
    final second = diffGradeResponse(
      GradeBaseline.decode(first.baseline.encode()),
      secondResp,
      timestamp: '2026-12-02T10:00:00Z',
    );
    expect(second, isNotNull);
    expect(second!.isFirstBaseline, isFalse);
    expect(second.newlyPublished.map((c) => c.id), ['2']);
    expect(second.scoreUpdated.map((c) => c.id), ['1']);

    // Checking an older semester must NOT wipe the current semester's baseline.
    const oldTermResp = GradeResponse(
      termId: '20252',
      courses: [
        GradeCourse(id: '9', name: '大学物理', credit: 3.0, score: '90', scoreValue: 90),
      ],
      summary: GradeSummary(courseCount: 1, creditTotal: 3.0),
      fetchedAt: '2026-12-02T10:05:00Z',
    );
    final oldTermDiff = diffGradeResponse(
      GradeBaseline.decode(second.baseline.encode()),
      oldTermResp,
      timestamp: '2026-12-02T10:05:00Z',
    );
    expect(oldTermDiff!.isFirstBaseline, isTrue);

    const thirdResp = GradeResponse(
      termId: '20261',
      courses: [
        GradeCourse(id: '1', name: '数据结构', credit: 4.0, score: '96', scoreValue: 96),
        GradeCourse(id: '2', name: '操作系统', credit: 3.0, score: '88', scoreValue: 88),
        GradeCourse(id: '3', name: '计算机网络', credit: 3.0, score: '92', scoreValue: 92),
      ],
      summary: GradeSummary(courseCount: 3, creditTotal: 10.0),
      fetchedAt: '2026-12-02T11:00:00Z',
    );
    final third = diffGradeResponse(
      GradeBaseline.decode(oldTermDiff.baseline.encode()),
      thirdResp,
      timestamp: '2026-12-02T11:00:00Z',
    );
    expect(third!.isFirstBaseline, isFalse);
    expect(third.newlyPublished.map((c) => c.id), ['3']);
    expect(third.scoreUpdated, isEmpty);
  });

  test('GradeBaseline upgrades legacy v1 single-term payloads cleanly', () {
    const legacyV1 =
        '{"version":1,"termId":"20261","entries":{"k":"v"},"updatedAt":"2026-12-01"}';
    final decoded = GradeBaseline.decode(legacyV1);
    expect(decoded, isNotNull);
    expect(decoded!.entriesFor('20261'), {'k': 'v'});
  });
}
