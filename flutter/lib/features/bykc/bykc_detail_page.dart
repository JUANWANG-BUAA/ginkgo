import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/bykc.dart';
import 'package:ginkgo_mirror/application/bykc_rules.dart';
import 'package:ginkgo_mirror/application/file_actions.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/bykc/bykc_detail_images.dart';
import 'package:ginkgo_mirror/shared/school_timestamp.dart';
import 'package:ginkgo_mirror/shared/today_time.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';

/// A projection of the fetched snapshot. Opening it sends no new request.
class BykcDetailPage extends StatefulWidget {
  const BykcDetailPage({
    super.key,
    required this.course,
    this.chosenRecord,
    this.conflicts = const [],
    this.imageSaver,
    this.onAddSelectReminder,
  });

  final BykcCourse course;
  final BykcChosenRecord? chosenRecord;
  final List<BykcConflictItem> conflicts;
  final GalleryImageSaver? imageSaver;
  final Future<String?> Function(BykcCourse course, DateTime remindAt)?
  onAddSelectReminder;

  @override
  State<BykcDetailPage> createState() => _BykcDetailPageState();
}

class _BykcDetailPageState extends State<BykcDetailPage> {
  bool _scheduling = false;
  bool _reminderAdded = false;
  String? _reminderMessage;

  Future<void> _scheduleReminder(DateTime remindAt) async {
    final handler = widget.onAddSelectReminder;
    if (handler == null || _scheduling || _reminderAdded) return;
    setState(() {
      _scheduling = true;
      _reminderMessage = null;
    });
    try {
      final result = await handler(widget.course, remindAt);
      if (mounted) {
        setState(() {
          _reminderAdded = true;
          _reminderMessage = result ?? '已加入个人待办提醒（开抢前 5 分钟）';
        });
      }
    } catch (_) {
      if (mounted) setState(() => _reminderMessage = '添加提醒失败，请稍后重试。');
    } finally {
      if (mounted) setState(() => _scheduling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final course = widget.course;
    final chosenRecord = widget.chosenRecord;
    final details = course.details;
    final remindAt = bykcSelectReminderTime(
      course,
      nowBeijing: todaySchoolNow(DateTime.now()),
    );
    Widget field(String label, String value) => AppleListTile(
      title: Text(
        label,
        style: GinkgoTypography.footnote.copyWith(
          color: CupertinoColors.secondaryLabel.resolveFrom(context),
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: GinkgoSpacing.compact),
        child: Text(
          value,
          style: TextStyle(
            fontSize: AppleDesign.bodyCondensedSize,
            color: CupertinoColors.label.resolveFrom(context),
          ),
        ),
      ),
    );
    final categories = [
      course.category,
      course.subcategory,
    ].whereType<String>().where((value) => value.trim().isNotEmpty).toSet();
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
        context,
      ),
      child: CustomScrollView(
        key: const Key('bykc-detail-scroll'),
        slivers: [
          const ApplePageHeader(
            largeTitle: Text('课程详情'),
            previousPageTitle: '博雅',
            border: null,
            section: '学业',
            subtitle: '查看活动课程与个人记录',
            icon: CupertinoIcons.book_solid,
          ),
          SliverList.list(
            children: [
              Padding(
                padding: const EdgeInsets.only(
                  left: GinkgoSpacing.xl,
                  top: GinkgoSpacing.xl,
                  right: GinkgoSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      categories.isEmpty ? '未分类' : categories.join(' / '),
                      style: GinkgoTypography.footnote.copyWith(
                        color: CupertinoColors.secondaryLabel.resolveFrom(
                          context,
                        ),
                      ),
                    ),
                    const SizedBox(height: GinkgoSpacing.sm),
                    Text(
                      course.name,
                      style: GinkgoTypography.title.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                        color: CupertinoColors.label.resolveFrom(context),
                      ),
                    ),
                    const SizedBox(height: GinkgoSpacing.sm),
                    Text(
                      course.teacher ?? '教师信息未提供',
                      style: GinkgoTypography.subheadline.copyWith(
                        color: CupertinoColors.secondaryLabel.resolveFrom(
                          context,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SummaryStrip(
                items: [
                  SummaryItem(
                    '开始时间',
                    schoolTimestampLabel(details?.start),
                    icon: CupertinoIcons.clock,
                  ),
                  SummaryItem(
                    '结束时间',
                    schoolTimestampLabel(details?.end),
                    icon: CupertinoIcons.clock,
                  ),
                  SummaryItem(
                    '上课地点',
                    course.position ?? '上游未提供',
                    icon: CupertinoIcons.location,
                  ),
                  if (details != null && details.campuses.isNotEmpty)
                    SummaryItem(
                      '校区',
                      details.campuses.join('、'),
                      icon: CupertinoIcons.map,
                    ),
                ],
                note: '课程信息按学校原文展示，未提供的字段写明未提供。',
              ),
              if (chosenRecord != null)
                AppleSection(
                  header: const Text('学习记录'),
                  children: [
                    _LearningResult(record: chosenRecord),
                    field(
                      '选课时间',
                      schoolTimestampLabel(chosenRecord.selectedAt),
                    ),
                  ],
                ),
              AppleSection(
                header: const Text('选课与人数'),
                children: [
                  field('选课状态', switch (chosenRecord != null
                      ? true
                      : details?.selected) {
                    true => '已选',
                    false => '未选',
                    _ => '上游未提供',
                  }),
                  field('当前人数', details?.enrolled?.toString() ?? '上游未提供'),
                  field('容量', details?.capacity?.toString() ?? '上游未提供'),
                  field('签到安排', switch (details?.hasSignConfig) {
                    true => '含签到安排，请在学校系统核对',
                    false => '未返回签到配置',
                    _ => '上游未提供',
                  }),
                ],
              ),
              if (widget.conflicts.isNotEmpty)
                AppleSection(
                  header: const Text('时间冲突提醒'),
                  footer: const Text('基于本机已加载课表与已选博雅计算，选课前请核对。'),
                  children: [
                    for (final conflict in widget.conflicts)
                      AppleListTile(
                        leading: Icon(
                          CupertinoIcons.exclamationmark_triangle_fill,
                          color: AppleDesign.statusDanger.resolveFrom(context),
                        ),
                        title: Text(
                          '${conflict.source}：${conflict.title}',
                          style: AppleDesign.callout,
                        ),
                        subtitle: Text(
                          conflict.timeLabel,
                          style: AppleDesign.footnote.copyWith(
                            color: CupertinoColors.secondaryLabel.resolveFrom(
                              context,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              AppleSection(
                header: const Text('选退课时间'),
                children: [
                  field('选课开始', schoolTimestampLabel(details?.selectStart)),
                  field('选课截止', schoolTimestampLabel(details?.selectEnd)),
                  field('退选截止', schoolTimestampLabel(details?.cancelEnd)),
                  if (remindAt != null && widget.onAddSelectReminder != null)
                    AppleListTile(
                      key: const Key('bykc-select-reminder-button'),
                      onTap: (_scheduling || _reminderAdded)
                          ? null
                          : () => _scheduleReminder(remindAt),
                      leading: Icon(
                        _reminderAdded
                            ? CupertinoIcons.checkmark_circle_fill
                            : CupertinoIcons.bell_fill,
                        color: _reminderAdded
                            ? AppleDesign.statusSuccess.resolveFrom(context)
                            : CupertinoTheme.of(context).primaryColor,
                      ),
                      title: Text(
                        _scheduling
                            ? '正在加入提醒…'
                            : _reminderAdded
                            ? '已加入开抢前 5 分钟提醒'
                            : '设开抢前 5 分钟本地提醒',
                        style: AppleDesign.callout.copyWith(
                          color: _reminderAdded
                              ? AppleDesign.statusSuccess.resolveFrom(context)
                              : CupertinoTheme.of(context).primaryColor,
                        ),
                      ),
                      subtitle: _reminderMessage == null
                          ? Text(
                              '写入个人待办（非精确系统提醒，省电策略下不保证准点）',
                              style: AppleDesign.caption.copyWith(
                                color: CupertinoColors.secondaryLabel
                                    .resolveFrom(context),
                              ),
                            )
                          : Text(
                              _reminderMessage!,
                              style: AppleDesign.footnote.copyWith(
                                color: AppleDesign.statusSuccess.resolveFrom(
                                  context,
                                ),
                              ),
                            ),
                    ),
                ],
              ),
              AppleSection(
                header: const Text('课程简介'),
                children: [
                  Padding(
                    padding: GinkgoSpacing.edgeInsetsCard,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        details?.summary ?? '上游未提供',
                        style: const TextStyle(
                          fontSize: AppleDesign.bodyCondensedSize,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (details != null && details.summaryImages.isNotEmpty)
                BykcDetailImagesSection(
                  courseId: course.id,
                  images: details.summaryImages,
                  imageSaver: widget.imageSaver,
                ),
              const SizedBox(height: GinkgoSpacing.bottomScrollClearance),
            ],
          ),
        ],
      ),
    );
  }
}

class _LearningResult extends StatelessWidget {
  const _LearningResult({required this.record});
  final BykcChosenRecord record;
  @override
  Widget build(BuildContext context) => Padding(
    padding: GinkgoSpacing.edgeInsetsCard,
    child: Wrap(
      spacing: GinkgoSpacing.xl,
      runSpacing: GinkgoSpacing.base,
      children: [
        for (final result in [
          (
            label: '考勤',
            value: record.attendanceLabel,
            positive: record.checkin == 1,
          ),
          (
            label: '考核结果',
            value: record.resultLabel,
            positive: record.passed == 1,
          ),
          (
            label: '成绩',
            value: record.score?.toString() ?? '上游未提供',
            positive: false,
          ),
        ])
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                result.label,
                style: GinkgoTypography.caption.copyWith(
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                ),
              ),
              const SizedBox(height: GinkgoSpacing.small),
              Text(
                result.value,
                style: GinkgoTypography.headline.copyWith(
                  color: result.positive
                      ? CupertinoColors.systemGreen.resolveFrom(context)
                      : CupertinoColors.label.resolveFrom(context),
                ),
              ),
            ],
          ),
      ],
    ),
  );
}
