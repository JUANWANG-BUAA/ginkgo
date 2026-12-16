import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/learning_file_actions.dart';
import 'package:ginkgo_mirror/application/learning_ports.dart';
import 'package:ginkgo_mirror/application/refresh_section.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/desktop_content_frame.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/spoc_visuals.dart';
import 'package:ginkgo_mirror/widgets/visual_section.dart';

import 'learning_widgets.dart';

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
  Widget build(BuildContext context) {
    final title = detail.value?.title ?? widget.announcement.title;
    final publishedAt = widget.announcement.publishedAt;
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);

    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
        context,
      ),
      navigationBar: const CupertinoNavigationBar(middle: Text('公告详情')),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: DesktopContentScope.desktopInsetFor(context),
          ),
          child: ListView(
            padding: const EdgeInsets.only(
              bottom: GinkgoSpacing.bottomScrollClearance,
            ),
            children: [
              AppleSection(
                compactHeader: true,
                children: [
                  Padding(
                    padding: GinkgoSpacing.edgeInsetsCard,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const ExcludeSemantics(
                          child: GinkgoIconTile(
                            icon: CupertinoIcons.bell_fill,
                            size: GinkgoIconTokens.lg,
                            iconSize: GinkgoIconTokens.glyphLg,
                            color: GinkgoColors.accent,
                          ),
                        ),
                        const SizedBox(width: GinkgoSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: GinkgoTypography.title2.copyWith(
                                  color: labelColor,
                                  fontWeight: FontWeight.w700,
                                  height: 1.25,
                                ),
                              ),
                              if (presentText(publishedAt)) ...[
                                const SizedBox(height: GinkgoSpacing.xs),
                                Text(
                                  '发布于 $publishedAt',
                                  style: GinkgoTypography.footnote.copyWith(
                                    color: secondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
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
                      tone: value.attachments.isNotEmpty
                          ? StatusTone.accent
                          : StatusTone.neutral,
                    ),
                    SummaryItem('公告编号', value.id, icon: CupertinoIcons.tag),
                  ],
                ),
                AppleSection(
                  header: TodaySectionHeader(
                    title: '公告正文',
                    icon: CupertinoIcons.doc_text,
                    iconColor: GinkgoColors.accent,
                  ),
                  children: [
                    if (presentText(value.content))
                      Padding(
                        padding: GinkgoSpacing.edgeInsetsCard,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: SpocSelectableText(
                            value.content!,
                            style: GinkgoTypography.bodyCondensed.copyWith(
                              textBaseline: TextBaseline.alphabetic,
                              height: 1.6,
                              color: labelColor,
                            ),
                          ),
                        ),
                      )
                    else
                      const AppleEmptyState(
                        icon: CupertinoIcons.doc_text,
                        title: '暂无正文',
                        description: '老师未填写文字内容。',
                      ),
                  ],
                ),
                if (value.attachments.isNotEmpty)
                  AppleSection(
                    header: TodaySectionHeader(
                      title: '附件',
                      badge: '${value.attachments.length} 个',
                      icon: CupertinoIcons.paperclip,
                      iconColor: GinkgoColors.accent,
                    ),
                    children: [
                      for (final file in value.attachments)
                        _AnnouncementAttachmentRow(
                          file: file,
                          download: () => _download(file.id),
                          saveFile: widget.saveFile,
                          isCurrent: widget.isCurrent,
                          contextToken:
                              '${widget.course}/${widget.column}/${widget.announcement.id}/${file.id}',
                        ),
                    ],
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AnnouncementAttachmentRow extends StatelessWidget {
  const _AnnouncementAttachmentRow({
    required this.file,
    required this.download,
    required this.saveFile,
    required this.isCurrent,
    required this.contextToken,
  });

  final LearningAttachment file;
  final Future<LearningDownload> Function() download;
  final LearningFileSaver? saveFile;
  final bool Function() isCurrent;
  final String contextToken;

  @override
  Widget build(BuildContext context) {
    final visual = spocFileVisual(file.name);
    final labelColor = CupertinoColors.label.resolveFrom(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: GinkgoSpacing.pageInset,
        vertical: GinkgoSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: GinkgoIconTile(
                  icon: visual.icon,
                  size: GinkgoIconTokens.md,
                  iconSize: GinkgoIconTokens.glyphMd,
                  color: visual.color,
                ),
              ),
              const SizedBox(width: GinkgoSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.name,
                      style: GinkgoTypography.bodyCondensed.copyWith(
                        fontWeight: FontWeight.w600,
                        color: labelColor,
                      ),
                    ),
                    const SizedBox(height: GinkgoSpacing.xs),
                    GinkgoBadge(
                      label: visual.badge,
                      icon: visual.icon,
                      color: visual.color,
                      compact: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: GinkgoSpacing.sm),
          Align(
            alignment: Alignment.centerRight,
            child: LearningFileButton(
              download: download,
              saveFile: saveFile,
              isCurrent: isCurrent,
              contextToken: contextToken,
              tint: visual.color,
            ),
          ),
        ],
      ),
    );
  }
}
