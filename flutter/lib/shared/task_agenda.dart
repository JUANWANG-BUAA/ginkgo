import 'package:ginkgo_mirror/application/local_tasks.dart';
import 'package:ginkgo_mirror/shared/homework_projection.dart';
import 'package:ginkgo_mirror/shared/today_time.dart';

/// One index per local snapshot. The original records keep their exact offsets
/// and date-only values for editing and reminder planning.
class TaskAgenda {
  TaskAgenda(List<LocalTaskRecord> items) {
    for (final task in items) {
      if (task.completed) {
        completed.add(task);
      } else if (task.due.isEmpty) {
        undated.add(task);
      } else {
        final due = todayDue(task.due);
        if (due == null) {
          uncertain.add(task);
        } else {
          _dated.add((task: task, due: due, order: _dated.length));
        }
      }
    }
    _dated.sort((a, b) {
      final time = a.due.compareTo(b.due);
      return time != 0 ? time : a.order.compareTo(b.order);
    });
  }

  final _dated = <({LocalTaskRecord task, DateTime due, int order})>[];
  final completed = <LocalTaskRecord>[];
  final undated = <LocalTaskRecord>[];
  final uncertain = <LocalTaskRecord>[];
  int get pendingCount => _dated.length + undated.length + uncertain.length;

  /// Ask the domain for the overdue boundary without one FFI call per row
  /// on every rebuild. A date-only item stays active until next midnight.
  TaskGroups at(DateTime now) {
    var start = 0;
    var end = _dated.length;
    while (start < end) {
      final mid = (start + end) ~/ 2;
      if (isHomeworkOverdue(_dated[mid].task.due, now)) {
        start = mid + 1;
      } else {
        end = mid;
      }
    }
    final tomorrow = DateTime.utc(now.year, now.month, now.day + 1);
    var later = start;
    while (later < _dated.length && _dated[later].due.isBefore(tomorrow)) {
      later++;
    }
    final groups = <String, Iterable<LocalTaskRecord>>{
      '今天截止': _dated.getRange(start, later).map((row) => row.task),
      '已逾期': _dated.reversed.skip(_dated.length - start).map((row) => row.task),
      '明天及以后': _dated.skip(later).map((row) => row.task),
      '时间待确认': uncertain,
      '无截止时间': undated,
    };
    final next = start == _dated.length
        ? null
        : homeworkCutoff(_dated[start].task.due);
    return TaskGroups(groups, next);
  }
}

class TaskGroups {
  const TaskGroups(this.sections, this.nextDeadline);
  final Map<String, Iterable<LocalTaskRecord>> sections;
  final DateTime? nextDeadline;
  Iterable<LocalTaskRecord> get pending =>
      sections.values.expand((rows) => rows);
}
