@Tags(['unit', 'widget'])
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/shared/course_visibility.dart';
import 'package:ginkgo_mirror/shared/reminders.dart';

import 'reminder_planner_fake.dart';

class _SlowCheckinService extends Fake implements MirrorService {
  Completer<CheckInResponse>? pendingCheckin;
  int checkinCalls = 0;

  @override
  bool get isDemo => false;

  @override
  Future<CheckInResponse> checkin({bool forceRefresh = false}) {
    checkinCalls++;
    return pendingCheckin?.future ??
        Future.value(
          const CheckInResponse(
            date: '2026-10-22',
            courses: [],
            fromCache: false,
            stale: false,
          ),
        );
  }

  @override
  Future<HomeworkResponse> homework({bool forceRefresh = false}) async =>
      const HomeworkResponse(
        termName: '合成学期',
        termCode: 'synthetic',
        items: [],
      );
}

class _RecordingReminderPlatform implements ReminderPlatform {
  final List<List<Map<String, Object>>> calls = [];

  @override
  Future<void> replace(List<Map<String, Object>> plans) async {
    calls.add(plans);
  }
}

void main() {
  group('Regression Tests - Lifecycle & Storage Safety', () {
    // Bug 3: reminder_controller late response after account switch must never
    // apply stale plans or reschedule on behalf of the replaced account.
    testWidgets(
      'reminderController: account switch mid-reconcile blocks old sync result',
      (tester) async {
        final slowCheckin = Completer<CheckInResponse>();
        final service = _SlowCheckinService()..pendingCheckin = slowCheckin;
        final platformA = _RecordingReminderPlatform();
        final platformB = _RecordingReminderPlatform();
        final plannerA = Planner();
        final plannerB = Planner();
        final controllers = <String, ReminderController>{};

        Widget mountFor(String account) => ReminderScope(
          service: service,
          account: account,
          controllerFactory: (svc, acc, vis) => controllers.putIfAbsent(
            acc,
            () => ReminderController(
              service: svc,
              account: acc,
              visibility: vis,
              persist: false,
              planner: acc == 'account-a' ? plannerA : plannerB,
              clock: () => DateTime.utc(2026, 10, 22, 0, 0),
              platform: acc == 'account-a' ? platformA : platformB,
            ),
          ),
          child: const SizedBox(),
        );

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpWidget(mountFor('account-a'));
        await tester.pump();
        expect(service.checkinCalls, 1);
        final controllerA = controllers['account-a']!;
        expect(controllerA.isDisposed, isFalse);

        // Switch account while account-a's initial checkin refresh is still in flight.
        service.pendingCheckin = null;
        await tester.pumpWidget(mountFor('account-b'));
        await tester.pump();
        expect(controllerA.isDisposed, isTrue);
        final platformACallsBeforeLateReply = platformA.calls.length;

        // Complete account-a's late network response with an active course.
        slowCheckin.complete(
          const CheckInResponse(
            date: '2026-10-22',
            courses: [
              CheckInCourse(
                id: 'late-course-from-a',
                courseName: '迟到课程',
                beginsAt: '08:00',
                endsAt: '09:35',
                status: CheckInStatus.notSigned,
                classroomName: '新主楼',
                mergedRecordCount: 1,
                conflicting: false,
                signInAllowed: true,
              ),
            ],
            fromCache: false,
            stale: false,
          ),
        );
        await tester.pump();

        // Old controller must NOT plan or push any reminder schedules after disposal.
        expect(plannerA.checkin, isEmpty);
        expect(platformA.calls.length, platformACallsBeforeLateReply);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        await tester.pumpWidget(const SizedBox());
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      },
    );

    // Bug 4: CourseVisibility handles save errors gracefully
    test(
      'courseVisibility: save error marks loadFailed and prevents overwrites',
      () async {
        var saveCalled = false;

        final controller = CourseVisibility(
          'test-account',
          save: (_) async {
            saveCalled = true;
            throw Exception('Storage error');
          },
        );
        addTearDown(controller.dispose);

        controller.ready = true;
        await controller.setHidden('iclass', 'course-1', true);

        expect(saveCalled, isTrue);
        expect(controller.loadFailed, isTrue);
        expect(controller.error, contains('保存到本机'));
      },
    );

    // Bug 4b: CourseVisibility without save/load callback stays in-memory
    test(
      'courseVisibility: in-memory mode (no callbacks) works without errors',
      () async {
        final controller = CourseVisibility('test-account');
        addTearDown(controller.dispose);

        controller.ready = true;
        await controller.setHidden('spoc', 'course-2', true);

        expect(controller.hidden('spoc', 'course-2'), isTrue);
        expect(controller.loadFailed, isFalse);
      },
    );
  });
}
