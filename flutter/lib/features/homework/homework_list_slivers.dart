import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/homework/homework_detail_page.dart';
import 'package:ginkgo_mirror/features/homework/homework_list_entries.dart';
import 'package:ginkgo_mirror/features/homework/homework_widgets.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/desktop_feedback.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/visual_section.dart';

const EdgeInsets _quickFilterPadding = EdgeInsets.only(
  left: GinkgoSpacing.pageInset,
  top: GinkgoSpacing.sm,
  right: GinkgoSpacing.pageInset,
);
const EdgeInsets _countHeaderPadding = EdgeInsets.fromLTRB(
  GinkgoSpacing.xl,
  GinkgoSpacing.md,
  GinkgoSpacing.xl,
  GinkgoSpacing.xs,
);
const EdgeInsets _groupHeaderPadding = EdgeInsets.fromLTRB(
  GinkgoSpacing.xl,
  GinkgoSpacing.base,
  GinkgoSpacing.xl,
  GinkgoSpacing.sm,
);

/// Builds the optional unknown-status filter, count header, grouped lazy
/// homework list (or calm empty state) for [HomeworkPage].
List<Widget> buildHomeworkListSlivers({
  required BuildContext context,
  required HomeworkResponse data,
  required List<HomeworkItem> visible,
  required int matchingCount,
  required int unknown,
  required int filter,
  required bool includeTeaching,
  required bool allPersonalSubmitted,
  required String search,
  required DateTime clock,
  required AcademicGateway service,
  required PlatformActions fileActions,
  required ValueChanged<int> onToggleFilter,
  required VoidCallback onShowAll,
  required VoidCallback onClearFilters,
  bool olderOverdueExpanded = false,
  VoidCallback? onToggleOlderOverdue,
  bool allSubmittedExpanded = false,
  VoidCallback? onToggleAllSubmitted,
  String? selectedId,
  ValueChanged<HomeworkItem>? onSelectItem,
}) {
  final hasSearch = search.trim().isNotEmpty;
  final otherMatches = hasSearch && visible.isEmpty && matchingCount > 0;
  final showAll = filter == 0 && !hasSearch && data.items.isNotEmpty;
  final dividerColor = GinkgoSurfaceTokens.dividerColor(context);
  final borderColor = GinkgoSurfaceTokens.borderColor(context);
  final bw = GinkgoSurfaceTokens.borderWidth;
  final radius = GinkgoSurfaceTokens.cardRadius(context);

  final entries = buildHomeworkRowEntries(
    visible: visible,
    filter: filter,
    hasSearch: hasSearch,
    clock: clock,
    olderOverdueExpanded: olderOverdueExpanded,
    onToggleOlderOverdue: onToggleOlderOverdue,
    allSubmittedExpanded: allSubmittedExpanded,
    onToggleAllSubmitted: onToggleAllSubmitted,
  );

  return [
    if (otherMatches)
      SliverToBoxAdapter(
        child: AppleSection(
          compactHeader: true,
          children: [
            AppleListTile(
              title: Text(
                '查看全部 $matchingCount 项匹配作业',
                style: TextStyle(
                  color: CupertinoTheme.of(context).primaryColor,
                ),
              ),
              subtitle: Text('「${homeworkFilterLabel(filter)}」中没有匹配项'),
              trailing: const CupertinoListTileChevron(),
              onTap: onShowAll,
            ),
          ],
        ),
      ),
    if (unknown > 0 || hasSearch || filter == 4)
      SliverToBoxAdapter(
        child: Padding(
          padding: _quickFilterPadding,
          child: Wrap(
            spacing: GinkgoSpacing.sm,
            runSpacing: GinkgoSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (unknown > 0)
                GinkgoActionButton(
                  label: '待确认 $unknown',
                  icon: CupertinoIcons.question_circle_fill,
                  variant: GinkgoButtonVariant.tinted,
                  tint: AppleDesign.statusUncertain,
                  selected: filter == 4,
                  pill: true,
                  onPressed: () => onToggleFilter(4),
                ),
              if (hasSearch || filter == 4)
                GinkgoActionButton(
                  label: '重置筛选',
                  variant: GinkgoButtonVariant.subtle,
                  pill: true,
                  onPressed: onClearFilters,
                ),
            ],
          ),
        ),
      ),
    if (!otherMatches)
      SliverToBoxAdapter(
        child: Padding(
          padding: _countHeaderPadding,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: GinkgoSpacing.sm,
            runSpacing: GinkgoSpacing.xs,
            children: [
              Text(
                '${visible.length} 项作业',
                style: GinkgoTypography.footnote.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: GinkgoTypography.tabularDigits,
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                ),
              ),
              if (filter == 2 && visible.isNotEmpty)
                Text(
                  '仅显示尚未提交记录',
                  style: GinkgoTypography.caption.copyWith(
                    color: CupertinoColors.tertiaryLabel.resolveFrom(context),
                  ),
                ),
            ],
          ),
        ),
      ),
    if (visible.isEmpty && !otherMatches)
      SliverToBoxAdapter(
        child: AppleEmptyState(
          icon: !includeTeaching && filter == 0 && !hasSearch
              ? CupertinoIcons.checkmark_circle
              : CupertinoIcons.doc_text,
          title: data.rolesComplete == false
              ? '作业来源尚未完整读取'
              : hasSearch
              ? '没有匹配的作业'
              : filter == 0 && allPersonalSubmitted
              ? '作业已全部提交'
              : filter == 0
              ? '暂无待提交作业'
              : filter == 1
              ? '暂无已提交作业'
              : filter == 2
              ? '暂无已截止作业'
              : '暂无作业',
          description: data.rolesComplete == false
              ? '部分课程的身份尚未核对，请检查课程范围并重试。'
              : hasSearch
              ? '清除搜索关键词后查看其他作业。'
              : filter == 0 && data.items.isNotEmpty
              ? '当前没有待提交项，可切换到已提交或全部查看历史记录。'
              : '当前课程范围内没有对应作业。',
          action: showAll ? '查看全部作业' : null,
          onAction: showAll ? onShowAll : null,
        ),
      ),
    if (visible.isNotEmpty)
      SliverList.builder(
        itemCount: entries.length,
        addAutomaticKeepAlives: false,
        itemBuilder: (context, index) {
          final entry = entries[index];
          if (entry is HomeworkGroupHeaderEntry) {
            return Padding(
              padding: _groupHeaderPadding,
              child: Semantics(
                header: true,
                child: TodaySectionHeader(
                  title: entry.title,
                  badge: entry.badge,
                  icon: entry.icon,
                  iconColor: entry.iconColor,
                ),
              ),
            );
          }

          final bool isFirst;
          final bool isLast;
          final bool selected;
          final Widget tileWidget;

          switch (entry) {
            case HomeworkGroupHeaderEntry():
              return const SizedBox.shrink();
            case HomeworkArchiveToggleEntry():
              isFirst = entry.isFirst;
              isLast = entry.isLast;
              selected = false;
              tileWidget = AppleListTile(
                leading: const GinkgoIconTile(
                  icon: CupertinoIcons.archivebox_fill,
                  size: GinkgoIconTokens.md,
                  iconSize: GinkgoIconTokens.glyphMd,
                  color: AppleDesign.statusInactive,
                ),
                title: Text(entry.title),
                subtitle: Text(entry.subtitle),
                trailing: Icon(
                  entry.expanded
                      ? CupertinoIcons.chevron_up
                      : CupertinoIcons.chevron_down,
                  size: GinkgoIconTokens.glyphSm,
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                ),
                onTap: entry.onToggle,
              );
            case HomeworkItemEntry():
              final item = entry.item;
              isFirst = entry.isFirst;
              isLast = entry.isLast;
              selected = selectedId != null && selectedId == item.id;
              tileWidget = HomeworkItemTile(
                item: item,
                clock: clock,
                emphasized: entry.emphasized,
                showCourseSubtitle: entry.showCourseSubtitle,
                onTap: onSelectItem != null
                    ? () => onSelectItem(item)
                    : () => Navigator.of(context).push(
                        CupertinoPageRoute<void>(
                          builder: (_) => HomeworkDetailPage(
                            fileActions: fileActions,
                            item: item,
                            service: service,
                          ),
                        ),
                      ),
              );
          }

          return Padding(
            padding: GinkgoSpacing.edgeInsetsPage,
            child: ClipRSuperellipse(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(isFirst ? radius : 0),
                bottom: Radius.circular(isLast ? radius : 0),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: GinkgoColors.secondaryGroupedBackground.resolveFrom(
                    context,
                  ),
                  border: Border(
                    top: isFirst
                        ? BorderSide(color: borderColor, width: bw)
                        : BorderSide.none,
                    bottom: isLast
                        ? BorderSide(color: borderColor, width: bw)
                        : BorderSide.none,
                    left: BorderSide(color: borderColor, width: bw),
                    right: BorderSide(color: borderColor, width: bw),
                  ),
                ),
                child: Column(
                  children: [
                    if (onSelectItem != null && entry is HomeworkItemEntry)
                      DesktopMasterSelection(
                        selected: selected,
                        child: tileWidget,
                      )
                    else
                      tileWidget,
                    if (!isLast)
                      Padding(
                        padding: GinkgoSpacing.edgeInsetsPage,
                        child: Container(
                          height: GinkgoSpacing.hairline,
                          color: dividerColor,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
  ];
}
