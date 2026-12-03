import 'dart:async';

import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/grade_baseline.dart';
import 'package:ginkgo_mirror/application/local_feature_store.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';

/// Lightweight, privacy-safe banner shown on TodayPage when a local grade diff
/// detected newly published or updated grades (count only; never shows scores).
class TodayGradeNoticeBanner extends StatefulWidget {
  const TodayGradeNoticeBanner({
    super.key,
    required this.accountId,
    required this.localStore,
    this.refreshToken = 0,
    this.onOpenGrades,
  });

  final String? accountId;
  final LocalFeatureStore? localStore;
  final int refreshToken;
  final VoidCallback? onOpenGrades;

  @override
  State<TodayGradeNoticeBanner> createState() => _TodayGradeNoticeBannerState();
}

class _TodayGradeNoticeBannerState extends State<TodayGradeNoticeBanner> {
  GradeNewNotice? _notice;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(TodayGradeNoticeBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.accountId != widget.accountId ||
        oldWidget.localStore != widget.localStore) {
      _generation++;
      _notice = null;
      _load();
    } else if (oldWidget.refreshToken != widget.refreshToken) {
      _load();
    }
  }

  Future<void> _load() async {
    final store = widget.localStore;
    final account = widget.accountId?.trim();
    if (store == null || account == null || account.isEmpty) return;
    final epoch = _generation;
    try {
      final raw = await store.read(account, kGradeNoticeNamespace);
      if (!mounted || epoch != _generation) return;
      final parsed = GradeNewNotice.decode(raw);
      if (parsed?.totalChanges != _notice?.totalChanges ||
          parsed?.termId != _notice?.termId) {
        setState(() => _notice = parsed);
      }
    } catch (_) {}
  }

  void _dismiss() {
    setState(() => _notice = null);
    final store = widget.localStore;
    final account = widget.accountId?.trim();
    if (store != null && account != null && account.isNotEmpty) {
      unawaited(
        store.delete(account, kGradeNoticeNamespace).catchError((Object _) {}),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final notice = _notice;
    if (notice == null) return const SizedBox.shrink();
    final parts = <String>[
      if (notice.newCount > 0) '新发布 ${notice.newCount} 门成绩',
      if (notice.updatedCount > 0) '${notice.updatedCount} 门成绩有更新',
    ];
    return AppleSection(
      children: [
        AppleListTile(
          key: const Key('today-grade-notice-banner'),
          onTap: () {
            _dismiss();
            widget.onOpenGrades?.call();
          },
          leading: Icon(
            CupertinoIcons.sparkles,
            color: AppleDesign.statusSuccess.resolveFrom(context),
          ),
          title: Text(parts.join('、'), style: AppleDesign.callout),
          subtitle: Text(
            '点击进入成绩页查看明细',
            style: AppleDesign.footnote.copyWith(
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
          trailing: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: _dismiss,
            child: const Text('忽略'),
          ),
        ),
      ],
    );
  }
}
