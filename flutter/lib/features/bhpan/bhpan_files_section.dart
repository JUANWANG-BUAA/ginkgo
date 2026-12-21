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
    this.canUpload = true,
    required this.onCreateFolder,
    required this.onUploadFile,
    required this.onItemMore,
  });

  final BhpanController controller;
  final bool canUpload;
  final VoidCallback onCreateFolder;
  final VoidCallback onUploadFile;
  final ValueChanged<BhpanItem> onItemMore;

  @override
  State<BhpanFilesSection> createState() => _BhpanFilesSectionState();
}

class _BhpanFilesSectionState extends State<BhpanFilesSection> {
  late final TextEditingController _filterController;
  int _lastDepth = 0;
  String? _lastFolderId;
  int _slideDirection = 1;

  @override
  void initState() {
    super.initState();
    _filterController = TextEditingController(
      text: widget.controller.localFilter,
    );
    _lastDepth = widget.controller.breadcrumbs.length;
    _lastFolderId = widget.controller.currentFolder?.id;
    widget.controller.addListener(_syncFilterFromController);
  }

  void _syncFilterFromController() {
    final desired = widget.controller.localFilter;
    if (_filterController.text != desired && desired.isEmpty) {
      _filterController.clear();
    }
    final nextDepth = widget.controller.breadcrumbs.length;
    final nextFolderId = widget.controller.currentFolder?.id;
    if (nextFolderId != _lastFolderId) {
      _slideDirection = nextDepth < _lastDepth ? -1 : 1;
      _lastDepth = nextDepth;
      _lastFolderId = nextFolderId;
    }
  }

  static IconData _rootKindIcon(BhpanRootKind kind) => switch (kind) {
    BhpanRootKind.personal => CupertinoIcons.person_crop_circle,
    BhpanRootKind.shared => CupertinoIcons.person_2,
    BhpanRootKind.department => CupertinoIcons.building_2_fill,
    BhpanRootKind.group => CupertinoIcons.rectangle_stack_person_crop,
  };

  @override
  void didUpdateWidget(BhpanFilesSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller.removeListener(_syncFilterFromController);
      widget.controller.addListener(_syncFilterFromController);
      _filterController.text = widget.controller.localFilter;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncFilterFromController);
    _filterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final onCreateFolder = widget.onCreateFolder;
    final onUploadFile = widget.onUploadFile;
    final onItemMore = widget.onItemMore;
    final secondaryColor = CupertinoColors.secondaryLabel.resolveFrom(context);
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
              failure: controller.quotaFailure,
              onRetry: controller.loadQuota,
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
                          GinkgoActionButton(
                            key: ValueKey('bhpan-root-${kind.name}'),
                            label: kind.label,
                            icon: _rootKindIcon(kind),
                            pill: true,
                            selected: controller.rootKind == kind,
                            variant: controller.rootKind == kind
                                ? GinkgoButtonVariant.tinted
                                : GinkgoButtonVariant.subtle,
                            onPressed: () => controller.selectRootKind(kind),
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
                      GinkgoActionButton(
                        buttonKey: const Key('bhpan-upload-button'),
                        label: '上传文件',
                        icon: CupertinoIcons.cloud_upload_fill,
                        variant: GinkgoButtonVariant.primary,
                        compact: false,
                        onPressed:
                            widget.canUpload &&
                                controller.canWriteCurrentFolder &&
                                !controller.hasRunningTransfer
                            ? onUploadFile
                            : null,
                      ),
                      GinkgoActionButton(
                        buttonKey: const Key('bhpan-mkdir-button'),
                        label: '新建文件夹',
                        icon: CupertinoIcons.folder_badge_plus,
                        variant: GinkgoButtonVariant.tinted,
                        compact: false,
                        onPressed:
                            controller.canWriteCurrentFolder &&
                                !controller.mutating
                            ? onCreateFolder
                            : null,
                      ),
                    ],
                  ),
                  GinkgoReveal(
                    visible:
                        !controller.canWriteCurrentFolder &&
                        controller.currentFolder != null,
                    child: Padding(
                      padding: const EdgeInsets.only(top: GinkgoSpacing.xs),
                      child: Text(
                        '当前为只读/共享文档库浏览模式；新建与上传仅在个人文档库开放。',
                        style: GinkgoTypography.footnote.copyWith(
                          color: secondaryColor,
                        ),
                      ),
                    ),
                  ),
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
                    BhpanBreadcrumbBar(
                      breadcrumbs: controller.breadcrumbs,
                      onSelect: controller.navigateToBreadcrumb,
                      onNavigateUp: controller.navigateUp,
                      navUpKey: const Key('bhpan-nav-up'),
                    ),
                    const SizedBox(height: GinkgoSpacing.xs),
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: GinkgoSpacing.touchTarget,
                      ),
                      child: CupertinoSearchTextField(
                        key: const Key('bhpan-local-filter'),
                        controller: _filterController,
                        placeholder: '在当前目录中筛选文件名',
                        onChanged: controller.setLocalFilter,
                      ),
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
        if (controller.dirFailure != null && listing != null)
          InlineStatusBanner(
            key: const Key('bhpan-dir-stale'),
            message:
                '${bhpanFailureMessage(controller.dirFailure!)}，正在展示上次目录。',
            onRetry: controller.loadingDir
                ? null
                : controller.refreshCurrentDirectory,
          ),
        GinkgoDirectionalSlide(
          direction: _slideDirection,
          child: AppleSection(
            key: ValueKey(
              'bhpan-dir-view-${controller.currentFolder?.id ?? controller.rootKind.name}',
            ),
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
                      : controller.canWriteCurrentFolder
                      ? '你可以新建文件夹或上传文件到此目录。'
                      : '当前只读目录暂无文件。',
                )
              else
                for (final item in visible)
                  BhpanItemTile(
                    item: item,
                    onTap: item.isFolder
                        ? () => controller.enterFolder(item)
                        : () => onItemMore(item),
                    onMore: () => onItemMore(item),
                  ),
            ],
          ),
        ),
      ],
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
    final accent = CupertinoTheme.of(context).primaryColor;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final color = selected ? accent : secondary;
    return Semantics(
      selected: selected,
      label: '按$label排序${selected ? (ascending ? '升序' : '降序') : ''}',
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: CupertinoButton(
          padding: EdgeInsets.zero,
          pressedOpacity: 1.0,
          minimumSize: GinkgoButtonTokens.minTarget,
          onPressed: onTap,
          child: AnimatedContainer(
            duration: GinkgoMotion.resolve(context, GinkgoMotion.micro),
            curve: GinkgoMotion.decelerate,
            padding: GinkgoButtonRecipes.paddingGhostCompact,
            decoration: BoxDecoration(
              color: selected
                  ? accent.withValues(alpha: 0.11)
                  : const Color(0x00000000),
              borderRadius: BorderRadius.circular(GinkgoRadii.pill),
              border: Border.all(
                color: selected
                    ? accent.withValues(alpha: 0.28)
                    : const Color(0x00000000),
                width: GinkgoSpacing.hairline,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: GinkgoTypography.footnote.copyWith(
                    color: color,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: GinkgoSpacing.xs),
                  GinkgoRotateChevron(
                    rotated: !ascending,
                    icon: CupertinoIcons.arrow_up,
                    rotatedTurns: 0.5,
                    size: GinkgoIconTokens.glyphXs,
                    color: accent,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
