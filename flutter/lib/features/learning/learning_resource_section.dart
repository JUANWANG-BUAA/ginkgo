import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/learning.dart';
import 'package:ginkgo_mirror/application/learning_file_actions.dart';
import 'package:ginkgo_mirror/application/refresh_section.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';
import 'package:ginkgo_mirror/widgets/spoc_visuals.dart';
import 'package:ginkgo_mirror/widgets/visual_section.dart';

import 'learning_widgets.dart';

/// 课程资料的目录浏览区：动态面包屑、按需筛选与分页、分类文件图标。
///
/// 只列当前目录的当前页；筛选不跨页。下载由用户主动发起，不会批量保存。
class LearningResourceSection extends StatelessWidget {
  const LearningResourceSection({
    super.key,
    required this.path,
    required this.page,
    required this.items,
    required this.resourceQuery,
    required this.resources,
    required this.supported,
    required this.hasContext,
    required this.saveFile,
    required this.contextToken,
    required this.onQueryChanged,
    required this.onNavigate,
    required this.onRefresh,
    required this.onDownload,
    required this.isCurrent,
    this.accentColor = GinkgoColors.accent,
    this.onOpenSource,
  });

  final List<CourseResource> path;
  final int page;
  final List<CourseResource> items;
  final String resourceQuery;
  final RefreshSection<LearningRead<CourseResourcePage>> resources;
  final bool supported;
  final bool hasContext;
  final LearningFileSaver? saveFile;
  final String contextToken;
  final ValueChanged<String> onQueryChanged;
  final void Function(List<CourseResource> nextPath, int nextPage) onNavigate;
  final VoidCallback onRefresh;
  final Future<LearningDownload> Function(CourseResource item) onDownload;
  final bool Function() isCurrent;
  final Color accentColor;
  final VoidCallback? onOpenSource;

  static const int _searchItemThreshold = 5;

  @override
  Widget build(BuildContext context) {
    final loaded = resources.value;
    final rawItems = loaded?.data.items ?? const <CourseResource>[];
    final hasNext = loaded?.data.hasNext ?? false;
    final showPagination = loaded != null && (page > 1 || hasNext);
    final showSearch =
        loaded != null &&
        (rawItems.length > _searchItemThreshold ||
            page > 1 ||
            hasNext ||
            resourceQuery.isNotEmpty);

    return AppleSection(
      header: TodaySectionHeader(
        title: path.isEmpty ? '课程资料' : path.last.name,
        badge: loaded != null && items.isNotEmpty ? '${items.length} 项' : null,
        icon: CupertinoIcons.folder_fill,
        iconColor: accentColor,
      ),
      children: [
        if (path.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              GinkgoSpacing.pageInset,
              GinkgoSpacing.sm,
              GinkgoSpacing.pageInset,
              GinkgoSpacing.xs,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: GinkgoSpacing.xs,
                  runSpacing: GinkgoSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    GinkgoActionButton(
                      key: const Key('learning-root'),
                      label: '根目录',
                      icon: CupertinoIcons.folder,
                      variant: GinkgoButtonVariant.subtle,
                      compact: true,
                      onPressed: () => onNavigate([], 1),
                    ),
                    for (var index = 0; index < path.length; index++)
                      GinkgoActionButton(
                        label: path[index].name,
                        variant: GinkgoButtonVariant.subtle,
                        compact: true,
                        selected: index == path.length - 1,
                        onPressed: () =>
                            onNavigate(path.take(index + 1).toList(), 1),
                      ),
                    GinkgoActionButton(
                      key: const Key('learning-parent'),
                      label: '返回上一级',
                      icon: CupertinoIcons.arrow_uturn_left,
                      variant: GinkgoButtonVariant.tinted,
                      tint: accentColor,
                      compact: true,
                      onPressed: () =>
                          onNavigate(path.take(path.length - 1).toList(), 1),
                    ),
                  ],
                ),
              ],
            ),
          ),
        if (showSearch)
          Padding(
            padding: GinkgoSpacing.edgeInsetsCard,
            child: CupertinoSearchTextField(
              key: ValueKey(
                'learning-resource-search-${path.map((f) => f.id).join('/')}/$page',
              ),
              placeholder: '筛选当前页资料名称',
              onChanged: (value) => onQueryChanged(value.trim()),
            ),
          ),
        if (!supported ||
            resources.loading ||
            resources.error != null ||
            loaded?.stale == true)
          LearningReadStatus(
            title: '资料',
            section: resources,
            supported: supported,
            onRefresh: onRefresh,
          ),
        if (loaded != null && items.isEmpty)
          AppleEmptyState(
            icon: CupertinoIcons.folder,
            title: resourceQuery.isEmpty ? '暂无资料' : '当前页没有匹配资料',
            description: resourceQuery.isEmpty
                ? '老师暂未在此目录上传课件或参考资料。'
                : '请尝试更换关键词，或进入其他目录查看。',
          ),
        for (final item in items)
          if (item.folder)
            AppleListTile(
              key: ValueKey('learning-resource-${item.id}'),
              title: Text(item.name),
              subtitle: Text(
                !hasContext && path.isNotEmpty ? '当前服务不支持更深层级，请前往官网' : '文件夹',
              ),
              leading: GinkgoIconTile(
                icon: CupertinoIcons.folder_fill,
                size: GinkgoIconTokens.md,
                iconSize: GinkgoIconTokens.glyphMd,
                color: accentColor,
              ),
              trailing: const CupertinoListTileChevron(),
              onTap: !hasContext && path.isNotEmpty
                  ? null
                  : () => onNavigate([...path, item], 1),
            )
          else
            _LearningFileRow(
              item: item,
              saveFile: saveFile,
              contextToken: contextToken,
              onDownload: () => onDownload(item),
              onOpenSource: onOpenSource,
              isCurrent: isCurrent,
            ),
        if (showPagination)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: GinkgoSpacing.pageInset,
              vertical: GinkgoSpacing.sm,
            ),
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: GinkgoSpacing.md,
              runSpacing: GinkgoSpacing.xs,
              children: [
                GinkgoActionButton(
                  key: const Key('learning-previous-page'),
                  label: '上一页',
                  icon: CupertinoIcons.chevron_left,
                  variant: GinkgoButtonVariant.subtle,
                  compact: true,
                  onPressed: page > 1
                      ? () => onNavigate(List.of(path), page - 1)
                      : null,
                ),
                Text(
                  '第 $page 页',
                  style: GinkgoTypography.footnote.copyWith(
                    fontWeight: FontWeight.w600,
                    fontFeatures: GinkgoTypography.tabularDigits,
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                  ),
                ),
                GinkgoActionButton(
                  key: const Key('learning-next-page'),
                  label: '下一页',
                  icon: CupertinoIcons.chevron_right,
                  variant: GinkgoButtonVariant.subtle,
                  compact: true,
                  onPressed: hasNext
                      ? () => onNavigate(List.of(path), page + 1)
                      : null,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _LearningFileRow extends StatelessWidget {
  const _LearningFileRow({
    required this.item,
    required this.saveFile,
    required this.contextToken,
    required this.onDownload,
    required this.onOpenSource,
    required this.isCurrent,
  });

  final CourseResource item;
  final LearningFileSaver? saveFile;
  final String contextToken;
  final Future<LearningDownload> Function() onDownload;
  final VoidCallback? onOpenSource;
  final bool Function() isCurrent;

  static const double _largeScaleThreshold = 1.3;

  @override
  Widget build(BuildContext context) {
    final visual = spocFileVisual(item.name, item.extension);
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final statusNote = item.downloadable
        ? (item.updatedAt ?? '更新时间未标注')
        : '学校限制下载';

    final Widget? actionWidget = item.downloadable
        ? LearningFileButton(
            key: ValueKey('learning-save-${item.id}'),
            download: onDownload,
            saveFile: saveFile,
            isCurrent: isCurrent,
            contextToken: contextToken,
            tint: visual.color,
            fullWidth: scale >= _largeScaleThreshold,
          )
        : (onOpenSource != null
              ? GinkgoActionButton(
                  label: '官网查看',
                  icon: CupertinoIcons.arrow_up_right,
                  variant: GinkgoButtonVariant.subtle,
                  compact: true,
                  onPressed: onOpenSource,
                )
              : null);

    final inlineAction = actionWidget != null && scale < _largeScaleThreshold;
    final badgeTone = switch (visual.badge) {
      'PDF' => StatusTone.danger,
      'PPT' => StatusTone.pending,
      '表格' => StatusTone.success,
      '压缩包' => StatusTone.accent,
      _ => StatusTone.neutral,
    };

    return Padding(
      key: ValueKey('learning-resource-${item.id}'),
      padding: const EdgeInsets.symmetric(
        horizontal: GinkgoSpacing.pageInset,
        vertical: GinkgoSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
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
                      item.name,
                      style: GinkgoTypography.bodyCondensed.copyWith(
                        fontWeight: FontWeight.w600,
                        color: labelColor,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: GinkgoSpacing.xs),
                    Wrap(
                      spacing: GinkgoSpacing.sm,
                      runSpacing: GinkgoSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SoftStatusTag(
                          label: visual.badge,
                          tone: badgeTone,
                        ),
                        Text(
                          statusNote,
                          style: GinkgoTypography.caption.copyWith(
                            color: secondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (inlineAction) ...[
                const SizedBox(width: GinkgoSpacing.sm),
                actionWidget,
              ],
            ],
          ),
          if (actionWidget != null && !inlineAction) ...[
            const SizedBox(height: GinkgoSpacing.sm),
            Align(alignment: Alignment.centerLeft, child: actionWidget),
          ],
        ],
      ),
    );
  }
}
