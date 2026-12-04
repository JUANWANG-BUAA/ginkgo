import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/features/homework/homework_detail_page.dart';
import 'package:ginkgo_mirror/features/homework/homework_projection.dart';
import 'package:ginkgo_mirror/features/tasks/tasks_page.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/shared/course_visibility.dart';
import 'package:ginkgo_mirror/shared/today_time.dart';

import 'today_checkin_section.dart';
import 'today_tasks_section.dart';

/// Opens the pages the today dashboard links to. Only one route may be
/// pushed at a time: a second tap while a page is still opening is ignored
/// instead of stacking routes on top of each other.
class TodayNavigator {
  bool _opening = false;

  /// True while a linked page is being opened.
  bool get opening => _opening;

  Future<void> openTasks(
    BuildContext context, {
    required MirrorService service,
    required PlatformActions fileActions,
    required String? storageRoot,
    required String? taskId,
    required bool Function() isCurrent,
    required Future<void> Function() reload,
    required void Function(String message) onFailure,
  }) async {
    if (_opening) return;
    _opening = true;
    try {
      if (!context.mounted || !isCurrent()) return;
      await Navigator.of(context).push(
        CupertinoPageRoute<void>(
          builder: (_) => TasksPage(
            storageRoot: storageRoot,
            service: service,
            fileActions: fileActions,
            academicService: service,
            initialTaskId: taskId,
          ),
        ),
      );
      if (context.mounted && isCurrent()) await reload();
    } catch (_) {
      if (context.mounted && isCurrent()) {
        onFailure('无法打开个人待办，请重试。');
      }
    } finally {
      _opening = false;
    }
  }

  Future<void> openHomework(
    BuildContext context, {
    required MirrorService service,
    required PlatformActions fileActions,
    required String? storageRoot,
    required HomeworkItem item,
    required bool Function() isCurrent,
    required Future<void> Function() reload,
    required void Function(String message) onFailure,
  }) async {
    if (_opening) return;
    _opening = true;
    try {
      await Navigator.of(context).push(
        CupertinoPageRoute<void>(
          builder: (_) => HomeworkDetailPage(
            item: item,
            fileActions: fileActions,
            service: service,
            taskService: service,
            storageRoot: storageRoot,
          ),
        ),
      );
      if (context.mounted && isCurrent()) await reload();
    } catch (_) {
      if (context.mounted && isCurrent()) {
        onFailure('无法打开个人待办，请重试。');
      }
    } finally {
      _opening = false;
    }
  }
}

/// True only when every Today section has confirmed, fresh, error-free data
/// and nothing remains scheduled, pending, or due for the current school day.
bool isAllQuietToday({
  required DateTime now,
  required int errorSections,
  required bool examsVisible,
  required TodayResponse? courseData,
  required HomeworkResponse? homeworkData,
  required TodayTasksSnapshot? tasksData,
  required CheckInResponse? checkinData,
  required CourseVisibility? visibility,
}) {
  if (errorSections > 0 ||
      examsVisible ||
      courseData == null ||
      homeworkData == null ||
      tasksData == null) {
    return false;
  }
  final today = DateTime.utc(now.year, now.month, now.day);
  if (courseData.courses.isNotEmpty || todayDate(courseData.date) != today) {
    return false;
  }
  if (checkinData != null) {
    final checkinDate = todayDate(checkinData.date);
    final checkinNeedsRefresh =
        checkinData.stale || checkinDate == null || checkinDate != today;
    if (checkinNeedsRefresh ||
        TodayCheckInSection.pendingCourses(
          checkinData,
          visibility: visibility,
          homework: homeworkData,
          todaySchedule: courseData,
        ).isNotEmpty) {
      return false;
    }
  }
  if (homeworkData.rolesComplete != true) return false;
  final personalHomework = personalHomeworkItems(
    homeworkData.items,
    visibility,
  );
  if (personalHomework.any(
    (item) =>
        item.status == HomeworkStatus.unknown ||
        (item.status == HomeworkStatus.pending &&
            !isHomeworkOverdue(item.dueAt, now)),
  )) {
    return false;
  }
  if (tasksData.items.any((task) => !task.completed)) return false;
  return true;
}
