import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_controller.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_widgets.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';

/// Main file-browser tab: document library switch, storage quota, folder
/// toolbar, breadcrumbs, local filter/sort, and directory item list.
class BhpanFilesSection extends StatefulWidget {
  const BhpanFilesSection({
    super.key,
    required this.controller,
    required this.onCreateFolder,
    required this.onUploadFile,
    required this.onItemMore,
  });

  final BhpanController controller;
  final VoidCallback onCreateFolder;
  final VoidCallback onUploadFile;
  final ValueChanged<BhpanItem> onItemMore;

  @override
  State<BhpanFilesSection> createState() => _BhpanFilesSectionState();
}

class _BhpanFilesSectionState extends State<BhpanFilesSection> {
  late final TextEditingController _filterController;

  @override
  void initState() {
    super.initState();
    _filterController = TextEditingController(
      text: widget.controller.localFilter,
    );
  }

  @override
  void didUpdateWidget(BhpanFilesSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_filterController.text != widget.controller.localFilter) {
      _filterController.text = widget.controller.localFilter;
    }
  }

  @override
  void dispose() {
    _filterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final onCreateFolder = widget.onCreateFolder;
    final onUploadFile = widget.onUploadFile;
    final onItemMore = widget.onItemMore;
    if (_filterController.text != controller.localFilter) {
      _filterController.value = TextEditingValue(
        text: controller.localFilter,
        selection: TextSelection.collapsed(
          offset: controller.localFilter.length,
        ),
      );
    }
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondaryColor = CupertinoColors.secondaryLabel.resolveFrom(context);
    final accent = GinkgoColors.accent.resolveFrom(context);
    final listing = controller.listing;
    final visible = controller.visibleItems;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppleSection(
          children: [
            BhpanQuotaCard(
              quota: controller.quota,
              loading: controller.loadingQuota,
            ),
            Padding(
              padding: GinkgoSpacing.edgeInsetsListTile,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final kind in BhpanRootKind.values) ...[
                          _LibraryChip(
                            key: ValueKey('bhpan-root-${kind.name}'),
                            label: kind.label,
                            selected: controller.rootKind == kind,
                            onTap: () => controller.selectRootKind(kind),
                          ),
                          const SizedBox(width: GinkgoSpacing.xs),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: GinkgoSpacing.sm),
                  Wrap(
                    spacing: GinkgoSpacing.sm,
                    runSpacing: GinkgoSpacing.xs,
                    children: [
                      CupertinoButton.filled(
                        key: const Key('bhpan-upload-button'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: GinkgoSpacing.md,
                          vertical: GinkgoSpacing.sm,
                        ),
                        minimumSize: const Size(
                          GinkgoSpacing.touchTarget,
                          GinkgoSpacing.touchTarget,
                        ),
                        onPressed:
                            controller.canWriteCurrentFolder &&
                                !controller.hasRunningTransfer
                            ? onUploadFile
                            : null,
                        child: const Text('上传文件'),
                      ),
                      CupertinoButton.tinted(
                        key: const Key('bhpan-mkdir-button'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: GinkgoSpacing.md,
                          vertical: GinkgoSpacing.sm,
                        ),
                        minimumSize: const Size(
                          GinkgoSpacing.touchTarget,
                          GinkgoSpacing.touchTarget,
                        ),
                        onPressed:
                            controller.canWriteCurrentFolder &&
                                !controller.mutating
                            ? onCreateFolder
                            : null,
                        child: const Text('新建文件夹'),
                      ),
                    ],
                  ),
                  if (!controller.canWriteCurrentFolder &&
                      controller.currentFolder != null) ...[
                    const SizedBox(height: GinkgoSpacing.xs),
                    Text(
                      '当前为只读/共享文档库浏览模式；新建与上传仅在个人文档库开放。',
                      style: GinkgoTypography.footnote.copyWith(
                        color: secondaryColor,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (controller.breadcrumbs.isNotEmpty)
              Padding(
                key: const Key('bhpan-breadcrumbs'),
                padding: GinkgoSpacing.edgeInsetsListTile,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          if (controller.breadcrumbs.length > 1)
                            CupertinoButton(
                              key: const Key('bhpan-nav-up'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: GinkgoSpacing.sm,
                              ),
                              minimumSize: const Size(
                                GinkgoSpacing.touchTarget,
                                GinkgoSpacing.touchTarget,
                              ),
                              onPressed: controller.navigateUp,
                              child: Icon(
                                CupertinoIcons.chevron_left,
                                color: accent,
                                semanticLabel: '返回上一级目录',
                              ),
                            ),
                          for (
                            var i = 0;
                            i < controller.breadcrumbs.length;
                            i++
                          ) ...[
                            if (i > 0)
                              Icon(
                                CupertinoIcons.chevron_forward,
                                size: GinkgoSpacing.md,
                                color: secondaryColor,
                              ),
                            CupertinoButton(
                              key: ValueKey('bhpan-crumb-$i'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: GinkgoSpacing.xs,
                              ),
                              minimumSize: const Size(
                                GinkgoSpacing.touchTarget,
                                GinkgoSpacing.touchTarget,
                              ),
                              onPressed: i == controller.breadcrumbs.length - 1
                                  ? null
                                  : () => controller.navigateToBreadcrumb(i),
                              child: Text(
                                controller.breadcrumbs[i].name,
                                style: GinkgoTypography.footnote.copyWith(
                                  color: i == controller.breadcrumbs.length - 1
                                      ? labelColor
                                      : accent,
                                  fontWeight:
                                      i == controller.breadcrumbs.length - 1
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: GinkgoSpacing.xs),
                    CupertinoSearchTextField(
                      key: const Key('bhpan-local-filter'),
                      controller: _filterController,
                      placeholder: '在当前目录中筛选文件名',
                      onChanged: controller.setLocalFilter,
                    ),
                    const SizedBox(height: GinkgoSpacing.xs),
                    Wrap(
                      spacing: GinkgoSpacing.sm,
                      runSpacing: GinkgoSpacing.xs,
                      children: [
                        for (final field in BhpanSortField.values)
                          _SortChip(
                            key: ValueKey('bhpan-sort-${field.name}'),
                            label: field.label,
                            selected: controller.sortField == field,
                            ascending: controller.sortAscending,
                            onTap: () => controller.setSort(field),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
        AppleSection(
          header: Row(
            children: [
              Expanded(
                child: Text(
                  listing == null ? '目录内容' : '目录内容（${visible.length} 项）',
                ),
              ),
              if (listing != null && !listing.complete)
                const GinkgoBadge(
                  label: '部分列表',
                  icon: CupertinoIcons.info_circle,
                  color: GinkgoColors.statusPending,
                ),
            ],
          ),
          children: [
            if (controller.loadingDir && listing == null)
              const SectionFeedback(
                key: Key('bhpan-dir-loading'),
                loading: true,
                label: '正在读取云盘目录',
                hasData: false,
              )
            else if (controller.dirFailure != null && listing == null)
              SectionFeedback(
                key: const Key('bhpan-dir-error'),
                loading: false,
                label: '云盘目录',
                hasData: false,
                error: bhpanFailureMessage(controller.dirFailure!),
                onRetry: controller.refreshCurrentDirectory,
              )
            else if (visible.isEmpty)
              AppleEmptyState(
                key: const Key('bhpan-dir-empty'),
                icon: CupertinoIcons.folder,
                title: controller.localFilter.trim().isNotEmpty
                    ? '当前目录无匹配项'
                    : '此目录为空',
                description: controller.localFilter.trim().isNotEmpty
                    ? '尝试清空筛选词，或切换到「全盘搜索」跨目录查找。'
                    : '你可以新建文件夹或上传文件到此目录。',
              )
            else ...[
              if (controller.dirFailure != null)
                InlineStatusBanner(
                  key: const Key('bhpan-dir-stale'),
                  message:
                      '${bhpanFailureMessage(controller.dirFailure!)}，正在展示上次目录。',
                  onRetry: controller.loadingDir
                      ? null
                      : controller.refreshCurrentDirectory,
                ),
              for (final item in visible)
                BhpanItemTile(
                  item: item,
                  onTap: item.isFolder
                      ? () => controller.enterFolder(item)
                      : () => onItemMore(item),
                  onMore: () => onItemMore(item),
                ),
            ],
          ],
        ),
      ],
    );
  }
}

class _LibraryChip extends StatelessWidget {
  const _LibraryChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = GinkgoColors.accent.resolveFrom(context);
    final fill = selected
        ? accent.withValues(alpha: 0.16)
        : CupertinoColors.tertiarySystemFill.resolveFrom(context);
    final textColor = selected
        ? accent
        : CupertinoColors.label.resolveFrom(context);
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size(
        GinkgoSpacing.touchTarget,
        GinkgoSpacing.touchTarget,
      ),
      onPressed: onTap,
      child: Semantics(
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: GinkgoSpacing.md,
            vertical: GinkgoSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(GinkgoRadii.pill),
          ),
          child: Text(
            label,
            style: GinkgoTypography.footnote.copyWith(
              color: textColor,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({
    super.key,
    required this.label,
    required this.selected,
    required this.ascending,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool ascending;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = GinkgoColors.accent.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final color = selected ? accent : secondary;
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: GinkgoSpacing.sm),
      minimumSize: const Size(
        GinkgoSpacing.touchTarget,
        GinkgoSpacing.touchTarget,
      ),
      onPressed: onTap,
      child: Semantics(
        selected: selected,
        label: '按$label排序${selected ? (ascending ? '升序' : '降序') : ''}',
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: GinkgoTypography.footnote.copyWith(
                color: color,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            if (selected) ...[
              const SizedBox(width: GinkgoSpacing.xs),
              Icon(
                ascending
                    ? CupertinoIcons.arrow_up
                    : CupertinoIcons.arrow_down,
                size: GinkgoSpacing.md,
                color: accent,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
