import '../application/contracts.dart';
import '../application/local_tasks_read.dart';
import '../application/notices.dart';
import '../application/service_health.dart';
import '../application/shuttle.dart';
import '../src/rust/api/live.dart' as live;
import '../src/rust/api/live/campus_info.dart' as live;
import '../src/rust/api/live/classroom.dart' as live;
import '../src/rust/api/live/public_catalog.dart' as live;
import '../src/rust/api/live/tasks.dart' as live;
import 'local_tasks_decode.dart';
import 'native_command.dart';
import 'notices_decode.dart';
import 'shuttle_decode.dart';

/// Campus card, public notices, shuttle timetable, empty classrooms, and local tasks.
mixin NativeCampusInfo {
  String? studentServiceUrl(String id) => live.studentServiceUrl(id: id);

  Future<live.CampusCardBalanceResponse> campusCardBalance() =>
      ServiceHealthTracker.shared.observe(
        ServiceEndpointId.campusCard,
        () => boundedNativeRead(() => live.loadCampusCardBalance()),
        failureOf: (r) => r.failure,
      );

  Future<NoticesRead> notices({bool forceRefresh = false}) =>
      ServiceHealthTracker.shared.observe(
        ServiceEndpointId.notices,
        () async => decodeNotices(
          await boundedNativeRead(
            () => live.loadNotices(forceRefresh: forceRefresh),
          ),
        ),
        failureOf: (r) => r.failure,
        staleOf: (r) => r.failure != null && r.data != null,
      );

  Future<ShuttleTimetableRead> shuttleTimetable() =>
      ServiceHealthTracker.shared.observe(
        ServiceEndpointId.shuttle,
        () async => decodeShuttleTimetable(
          await boundedNativeRead(() => live.loadShuttleTimetable()),
        ),
        failureOf: (r) => r.failure,
        staleOf: (r) => r.failure != null && r.data != null,
      );

  Future<ClassroomResponse> classrooms(DemoScope scope, ClassroomQuery query) =>
      ServiceHealthTracker.shared.observe(
        ServiceEndpointId.classroom,
        () => boundedNativeRead(
          () => live.loadClassrooms(
            scope: live.LiveScope(
              campus: scope.campus,
              date: scope.date,
              forceRefresh: scope.forceRefresh,
            ),
            query: query,
          ),
        ),
        failureOf: (r) => r.failure,
        staleOf: (r) => r.failure != null && r.fetchedAt != null,
        cachedOf: (r) => r.fromCache,
      );

  Future<LocalTasksRead> editTasks({
    required String root,
    required String action,
    String? id,
    String? title,
    String? due,
    bool? completed,
  }) async => decodeLocalTasks(
    await boundedNativeRead(
      () => live.editTasks(
        root: root,
        demo: false,
        action: action,
        id: id,
        title: title,
        due: due,
        completed: completed,
      ),
    ),
  );
}
