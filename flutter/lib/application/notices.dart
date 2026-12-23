import 'package:ginkgo_mirror/application/contracts.dart';

/// One public notice from a school bulletin board. The publish date is never a
/// personal deadline and never creates a reminder.
class Notice {
  const Notice({
    this.board = NoticeBoard.news,
    required this.title,
    required this.summary,
    required this.publishedAt,
    required this.url,
  });

  final NoticeBoard board;
  final String title, summary, publishedAt, url;
}

class NoticesRead {
  const NoticesRead({this.data, this.failure});
  final List<Notice>? data;
  final FailureCode? failure;
}

enum NoticeBoard {
  news('新闻网'),
  academic('教务部'),
  graduate('研究生院'),
  students('学生中心'),
  sports('体育部');

  const NoticeBoard(this.label);
  final String label;
}

abstract interface class DepartmentNoticesGateway {
  Future<NoticesRead> departmentNotices(
    NoticeBoard board, {
    bool forceRefresh = false,
  });
}
