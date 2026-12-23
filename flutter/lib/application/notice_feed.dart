import 'package:ginkgo_mirror/application/failure_message.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/notices.dart';
import 'package:ginkgo_mirror/application/refresh_section.dart';
import 'package:ginkgo_mirror/application/safe_change_notifier.dart';

/// Title-based highlights only. A publication date is never a deadline.
final _important = RegExp(
  '补退选|退补选|选课|缓考|补考|考试安排|考试报名|免修|学籍|毕业申请|学位申请|推免|报名|申报|奖学金|助学|绿色通道|体测|体育课|课外锻炼|阳光打卡|停水|停电|停网|封闭|放假|校车|报销|服务大厅|系统维护|截止',
);

extension NoticeHighlight on Notice {
  bool get highlighted => _important.hasMatch(title);
}

/// One independently retryable snapshot per source. A slow board never
/// withholds the other results, including on the first visit.
class NoticeFeed extends SafeChangeNotifier {
  NoticeFeed(this.news, this.departments) {
    for (final board in NoticeBoard.values) {
      if (board != NoticeBoard.news && departments == null) continue;
      sections[board] = RefreshSection<List<Notice>>()
        ..addListener(notifyListeners);
    }
  }
  final NoticeGateway news;
  final DepartmentNoticesGateway? departments;
  final sections = <NoticeBoard, RefreshSection<List<Notice>>>{};
  bool get busy => sections.values.any((s) => s.loading);
  bool get hasSnapshot => sections.values.any((s) => s.value != null);
  List<NoticeBoard> get failed =>
      sections.keys.where((b) => sections[b]!.error != null).toList();
  List<Notice> get items {
    final result = [for (final s in sections.values) ...?s.value];
    // A single board keeps its published order, including pinned rows.
    if (departments == null) return result;
    result.sort((a, b) {
      final date = b.publishedAt.compareTo(a.publishedAt);
      return date != 0 ? date : a.board.index.compareTo(b.board.index);
    });
    return result;
  }

  Future<void> load({bool force = false, Iterable<NoticeBoard>? only}) async {
    await Future.wait([
      for (final board in (only ?? sections.keys).toList())
        sections[board]!.refresh(
          () async {
            final result = board == NoticeBoard.news
                ? await news.notices(forceRefresh: force)
                : await departments!.departmentNotices(
                    board,
                    forceRefresh: force,
                  );
            final failure =
                result.failure ??
                (result.data == null ? FailureCode.changedResponse : null);
            return SectionResult(
              value: result.data
                  ?.map(
                    (row) => Notice(
                      title: row.title,
                      summary: row.summary,
                      publishedAt: row.publishedAt,
                      url: row.url,
                      board: board,
                    ),
                  )
                  .toList(),
              failure: failure,
              error: failure == null ? null : failureMessage(failure),
            );
          },
          fallbackError: failureMessage(null),
          force: force,
        ),
    ]);
  }

  @override
  void dispose() {
    for (final section in sections.values) {
      section.dispose();
    }
    super.dispose();
  }
}
