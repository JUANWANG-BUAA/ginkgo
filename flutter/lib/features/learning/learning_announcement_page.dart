import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/learning_file_actions.dart';
import 'package:ginkgo_mirror/application/learning_ports.dart';
import 'package:ginkgo_mirror/application/refresh_section.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';

import 'learning_widgets.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';

class LearningAnnouncementPage extends StatefulWidget {
  const LearningAnnouncementPage({
    super.key,
    required this.service,
    required this.course,
    required this.announcement,
    required this.isCurrent,
    this.column,
    this.saveFile,
  });
  final Object service;
  final String course;
  final String? column;
  final CourseAnnouncement announcement;
  final bool Function() isCurrent;
  final LearningFileSaver? saveFile;
  @override
  State<LearningAnnouncementPage> createState() =>
      LearningAnnouncementPageState();
}

class LearningAnnouncementPageState extends State<LearningAnnouncementPage> {
  final detail = RefreshSection<CourseAnnouncementDetail>();
  @override
  void initState() {
    super.initState();
    detail.addListener(_changed);
    _load();
  }

  @override
  void didUpdateWidget(covariant LearningAnnouncementPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service ||
        oldWidget.course != widget.course ||
        oldWidget.column != widget.column ||
        oldWidget.announcement.id != widget.announcement.id) {
      detail
        ..invalidate()
        ..value = null
        ..error = null
        ..loading = false;
      _load();
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _load() => detail.refresh(() async {
    final ports = LearningPorts.resolve(widget.service);
    final context = ports.context;
    final gateway = ports.announcements;
    final column = widget.column;
    final value = context != null && column != null
        ? await context.courseAnnouncementDetailIn(
            widget.course,
            column,
            widget.announcement.id,
          )
        : gateway != null
        ? await gateway.courseAnnouncementDetail(
            widget.course,
            widget.announcement.id,
          )
        : throw StateError('公告服务暂不可用');
    if (!widget.isCurrent()) throw StateError('上下文已改变');
    return SectionResult(value: value);
  }, fallbackError: '公告读取失败，请重试或前往官网');
  Future<LearningDownload> _download(String file) {
    final ports = LearningPorts.resolve(widget.service);
    final context = ports.context;
    final column = widget.column;
    if (context != null && column != null) {
      return context.courseAnnouncementAttachmentIn(
        widget.course,
        column,
        widget.announcement.id,
        file,
      );
    }
    final gateway = ports.announcements;
    if (gateway != null) {
      return gateway.courseAnnouncementAttachment(
        widget.course,
        widget.announcement.id,
        file,
      );
    }
    return Future<LearningDownload>.error(StateError('公告附件服务暂不可用'));
  }

  @override
  void dispose() {
    detail.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
      context,
    ),
    navigationBar: const CupertinoNavigationBar(middle: Text('公告详情')),
    child: SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: GinkgoSpacing.bottomScrollClearance),
        children: [
          LearningText(
            detail.value?.title ?? widget.announcement.title,
            heading: true,
          ),
          SectionFeedback(
            loading: detail.loading,
            label: '正在读取公告…',
            hasData: detail.value != null,
            error: detail.error,
            onRetry: _load,
          ),
          if (detail.value case final value?) ...[
            SummaryStrip(
              items: [
                SummaryItem(
                  '附件',
                  '${value.attachments.length} 个',
                  icon: CupertinoIcons.paperclip,
                ),
                SummaryItem('公告编号', value.id, icon: CupertinoIcons.tag),
              ],
            ),
            LearningText(presentText(value.content) ? value.content! : '暂无正文'),
            if (value.attachments.isNotEmpty)
              AppleSection(
                header: const Text('附件'),
                children: [
                  for (final file in value.attachments)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppleListTile(
                          title: Text(file.name),
                          subtitle: const Text('公告附件'),
                        ),
                        LearningFileButton(
                          download: () => _download(file.id),
                          saveFile: widget.saveFile,
                          isCurrent: widget.isCurrent,
                          contextToken:
                              '${widget.course}/${widget.column}/${widget.announcement.id}/${file.id}',
                        ),
                      ],
                    ),
                ],
              ),
          ],
        ],
      ),
    ),
  );
}
