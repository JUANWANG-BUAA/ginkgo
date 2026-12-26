import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/features/today/today_exam_section.dart';

import 'today_v2_widget_test.dart' show TodayFake, host, page, size;

class ExamFake extends TodayFake {
  final requests = <Completer<ScheduleResponse>>[];
  bool fail = false;

  @override
  Future<ScheduleResponse> schedule({
    String? termId,
    int? week,
    bool forceRefresh = false,
  }) {
    if (fail) return Future.error(StateError('synthetic exam failure'));
    final completer = Completer<ScheduleResponse>();
    requests.add(completer);
    return completer.future;
  }
}

const exams = ScheduleResponse(
  terms: [],
  weeks: [],
  termId: 's',
  weekNumber: 1,
  courses: [],
  exams: [
    ScheduleExam(
      id: 'exam-a',
      courseName: '考试A',
      examDate: '2026-10-23',
      startTime: '09:00',
      examPlace: '主楼101',
    ),
  ],
  fetchedAt: '2026-10-22T01:00:00Z',
);
const noExams = ScheduleResponse(
  terms: [],
  weeks: [],
  termId: 's',
  weekNumber: 1,
  courses: [],
  exams: [],
);

void main() {
  testWidgets('replacing the service cannot show all-clear alongside an exam', (
    tester,
  ) async {
    size(tester);
    for (var i = 0; i < 2; i++) {
      final service = ExamFake()
        ..assignments = const HomeworkResponse(
          termName: '合成学期',
          termCode: 'synthetic',
          items: [],
          rolesComplete: true,
        );
      await tester.pumpWidget(host(page(service)));
      service.requests.single.complete(exams);
      await tester.pumpAndSettle();
      expect(find.text('考试A'), findsOneWidget);
      expect(find.byKey(const Key('today-all-clear')), findsNothing);
    }
  });

  testWidgets('exam card appears only when there is an upcoming exam', (
    tester,
  ) async {
    size(tester);
    final fake = ExamFake();
    String? opened;
    await tester.pumpWidget(
      host(
        TodayExamSection(
          service: fake,
          now: DateTime.utc(2026, 10, 22, 9),
          onOpen: (id) => opened = id,
        ),
      ),
    );
    expect(find.text('近期考试'), findsOneWidget);
    expect(find.text('正在核对考试安排…'), findsOneWidget);

    fake.requests.single.complete(exams);
    await tester.pumpAndSettle();
    expect(find.text('近期考试'), findsOneWidget);
    expect(find.text('考试A'), findsOneWidget);
    expect(find.text('课程A'), findsNothing);
    expect(find.text('作业A'), findsNothing);
    expect(find.text('签到A'), findsNothing);
    await tester.tap(find.text('考试A'));
    expect(opened, 'schedule');
  });

  testWidgets('confirmed empty is hidden and a failed read stays visible', (
    tester,
  ) async {
    size(tester);
    final fake = ExamFake();
    await tester.pumpWidget(
      host(TodayExamSection(service: fake, now: DateTime.utc(2026, 10, 22, 9))),
    );
    fake.requests.single.complete(noExams);
    await tester.pumpAndSettle();
    expect(find.text('近期考试'), findsNothing);
    expect(find.byKey(const Key('today-exams')), findsNothing);

    final failed = ExamFake()..fail = true;
    await tester.pumpWidget(
      host(
        TodayExamSection(service: failed, now: DateTime.utc(2026, 10, 22, 9)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('近期考试'), findsOneWidget);
    expect(find.text('考试安排暂不可用'), findsOneWidget);
    expect(find.text('课表'), findsOneWidget);
  });

  testWidgets('gateway replacement discards late exams', (tester) async {
    size(tester);
    final first = ExamFake();
    final second = ExamFake();
    Widget page(ExamFake service) => host(
      TodayExamSection(service: service, now: DateTime.utc(2026, 10, 22, 9)),
    );
    await tester.pumpWidget(page(first));
    await tester.pumpWidget(page(second));

    expect(second.requests, hasLength(1));
    first.requests.single.complete(exams);
    await tester.pump();
    expect(find.text('近期考试'), findsOneWidget);
    expect(find.text('考试A'), findsNothing);
    second.requests.single.complete(noExams);
    await tester.pumpAndSettle();
    expect(find.text('近期考试'), findsNothing);
  });

  testWidgets(
    'a failed exam snapshot cannot replace the last success with zero',
    (tester) async {
      size(tester);
      final service = ExamFake();
      Widget view(int refresh) => host(
        TodayExamSection(
          service: service,
          now: DateTime.utc(2026, 10, 22, 9),
          refreshToken: refresh,
        ),
      );
      await tester.pumpWidget(view(0));
      service.requests.single.complete(exams);
      await tester.pumpAndSettle();
      await tester.pumpWidget(view(1));
      service.requests.last.complete(
        const ScheduleResponse(
          terms: [],
          weeks: [],
          termId: 's',
          weekNumber: 1,
          courses: [],
          exams: [],
          fetchedAt: '2026-10-21T01:00:00Z',
          failure: FailureCode.networkUnreachable,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('考试A'), findsOneWidget);
      expect(find.text('0 场'), findsNothing);
      expect(find.textContaining('10月22日 09:00'), findsOneWidget);
      await tester.pumpWidget(view(2));
      await tester.pump();
      expect(find.textContaining('旧数据'), findsWidgets);
      service.requests.last.complete(noExams);
      await tester.pumpAndSettle();
      expect(find.text('近期考试'), findsNothing);
    },
  );

  testWidgets('an empty fallback does not confirm a zero exam count', (
    tester,
  ) async {
    size(tester);
    final service = ExamFake();
    await tester.pumpWidget(
      host(
        TodayExamSection(service: service, now: DateTime.utc(2026, 10, 22, 9)),
      ),
    );
    service.requests.single.complete(
      const ScheduleResponse(
        terms: [],
        weeks: [],
        termId: 's',
        weekNumber: 1,
        courses: [],
        exams: [],
        fetchedAt: '2026-10-21T01:00:00Z',
        failure: FailureCode.networkUnreachable,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('近期考试'), findsOneWidget);
    expect(find.text('0 场'), findsNothing);
    expect(find.textContaining('10月21日 09:00'), findsOneWidget);
  });
}
