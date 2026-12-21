import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_controller.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_widgets.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_hero_card.dart';

/// Received share link opener and isolated share folder browser.
class BhpanShareSection extends StatefulWidget {
  const BhpanShareSection({
    super.key,
    required this.controller,
    this.canSaveToPersonal = true,
    this.canUpload = true,
    required this.onItemMore,
    required this.onSaveShareRoot,
    required this.onUploadToShare,
  });

  final BhpanController controller;
  final bool canSaveToPersonal;
  final bool canUpload;
  final ValueChanged<BhpanItem> onItemMore;
  final ValueChanged<BhpanItem> onSaveShareRoot;
  final VoidCallback onUploadToShare;

  @override
  State<BhpanShareSection> createState() => _BhpanShareSectionState();
}

class _BhpanShareSectionState extends State<BhpanShareSection> {
  final TextEditingController _linkController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  void dispose() {
    _linkController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    await widget.controller.openShareInput(
      _linkController.text,
      password: _passwordController.text,
    );
  }

  void _fillDemo(String linkText, {String password = ''}) {
    _linkController.text = linkText;
    _passwordController.text = password;
    widget.controller.openShareInput(linkText, password: password);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondaryColor = CupertinoColors.secondaryLabel.resolveFrom(context);
    final share = controller.activeShare;
    final isDemo = controller.gateway?.isSyntheticDemo ?? false;
    final shareHost = controller.gateway?.shareHost ?? '';
    final openButton = GinkgoActionButton(
      buttonKey: const Key('bhpan-share-open-button'),
      label: '打开分享',
      icon: CupertinoIcons.link,
      variant: GinkgoButtonVariant.primary,
      compact: false,
      expanded: true,
      busy: controller.loadingShare,
      onPressed: _open,
    );
    final closeButton = GinkgoActionButton(
      buttonKey: const Key('bhpan-share-close-button'),
      label: '关闭',
      icon: CupertinoIcons.xmark,
      variant: GinkgoButtonVariant.subtle,
      compact: false,
      onPressed: controller.closeActiveShare,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppleSection(
          header: const Text('打开他人分享链接'),
          footer: const Text('可直接粘贴含分享链接和提取码的整段消息。'),
          children: [
            Padding(
              padding: GinkgoSpacing.edgeInsetsCard,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    label: '分享链接、文案或标识',
                    child: CupertinoTextField(
                      key: const Key('bhpan-share-link-input'),
                      controller: _linkController,
                      placeholder: '粘贴分享链接、文案或标识',
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) => _open(),
                      style: GinkgoTypography.callout.copyWith(
                        color: labelColor,
                      ),
                      placeholderStyle: GinkgoTypography.callout.copyWith(
                        color: CupertinoColors.placeholderText.resolveFrom(
                          context,
                        ),
                      ),
                      padding: GinkgoButtonTokens.paddingCompact,
                      decoration: BoxDecoration(
                        color: CupertinoColors.tertiarySystemFill.resolveFrom(
                          context,
                        ),
                        borderRadius: BorderRadius.circular(GinkgoRadii.button),
                      ),
                      clearButtonMode: OverlayVisibilityMode.editing,
                    ),
                  ),
                  const SizedBox(height: GinkgoSpacing.sm),
                  Semantics(
                    label: controller.sharePasswordRequired
                        ? '提取码（必填）'
                        : '提取码（可选）',
                    child: CupertinoTextField(
                      key: const Key('bhpan-share-password-input'),
                      controller: _passwordController,
                      placeholder: controller.sharePasswordRequired
                          ? '请输入提取码（必填）'
                          : '提取码（可选）',
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _open(),
                      style: GinkgoTypography.callout.copyWith(
                        color: labelColor,
                      ),
                      placeholderStyle: GinkgoTypography.callout.copyWith(
                        color: CupertinoColors.placeholderText.resolveFrom(
                          context,
                        ),
                      ),
                      padding: GinkgoButtonTokens.paddingCompact,
                      decoration: BoxDecoration(
                        color: CupertinoColors.tertiarySystemFill.resolveFrom(
                          context,
                        ),
                        borderRadius: BorderRadius.circular(GinkgoRadii.button),
                      ),
                      clearButtonMode: OverlayVisibilityMode.editing,
                    ),
                  ),
                  const SizedBox(height: GinkgoSpacing.md),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final stacked =
                          share != null &&
                          (constraints.maxWidth < 300 ||
                              MediaQuery.textScalerOf(context).scale(1) > 1.35);
                      if (stacked) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            openButton,
                            const SizedBox(height: GinkgoSpacing.sm),
                            closeButton,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: openButton),
                          if (share != null) ...[
                            const SizedBox(width: GinkgoSpacing.sm),
                            closeButton,
                          ],
                        ],
                      );
                    },
                  ),
                  if (controller.shareError != null &&
                      (share == null || controller.shareListing != null)) ...[
                    const SizedBox(height: GinkgoSpacing.sm),
                    Semantics(
                      liveRegion: true,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            CupertinoIcons.exclamationmark_circle_fill,
                            size: GinkgoIconTokens.glyphSm,
                            color: GinkgoColors.statusDanger.resolveFrom(
                              context,
                            ),
                          ),
                          const SizedBox(width: GinkgoSpacing.sm),
                          Expanded(
                            child: Text(
                              controller.shareError!,
                              key: const Key('bhpan-share-error'),
                              style: GinkgoTypography.footnote.copyWith(
                                color: GinkgoColors.statusDanger.resolveFrom(
                                  context,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (isDemo && shareHost.isNotEmpty) ...[
                    const SizedBox(height: GinkgoSpacing.md),
                    Text(
                      '离线演示样例（点击即测）：',
                      style: GinkgoTypography.footnote.copyWith(
                        color: secondaryColor,
                      ),
                    ),
                    const SizedBox(height: GinkgoSpacing.xs),
                    Wrap(
                      spacing: GinkgoSpacing.sm,
                      runSpacing: GinkgoSpacing.xs,
                      children: [
                        GinkgoActionButton(
                          key: const Key('bhpan-share-sample-demo01'),
                          label: '免密资料包',
                          icon: CupertinoIcons.link,
                          pill: true,
                          variant: GinkgoButtonVariant.tinted,
                          onPressed: () =>
                              _fillDemo('https://$shareHost/link/DEMO01'),
                        ),
                        GinkgoActionButton(
                          key: const Key('bhpan-share-sample-demo02'),
                          label: '含提取码可上传',
                          icon: CupertinoIcons.lock,
                          pill: true,
                          variant: GinkgoButtonVariant.tinted,
                          onPressed: () => _fillDemo(
                            '老师分享了作业目录：https://$shareHost/link/DEMO02 提取码：buaa',
                          ),
                        ),
                        GinkgoActionButton(
                          key: const Key('bhpan-share-sample-demo03'),
                          label: '单文件分享',
                          icon: CupertinoIcons.doc_text,
                          pill: true,
                          variant: GinkgoButtonVariant.tinted,
                          onPressed: () => _fillDemo('DEMO03'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        if (controller.loadingShare && share == null)
          const AppleSection(
            children: [
              SectionFeedback(
                loading: true,
                label: '正在解析分享链接',
                hasData: false,
              ),
            ],
          )
        else if (share != null) ...[
          AppleSection(
            header: Text('分享内容 · ${share.shareId}'),
            children: [
              Padding(
                key: const Key('bhpan-active-share-card'),
                padding: GinkgoSpacing.edgeInsetsCard,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      share.title,
                      style: GinkgoTypography.headline.copyWith(
                        color: labelColor,
                      ),
                    ),
                    const SizedBox(height: GinkgoSpacing.sm),
                    Wrap(
                      spacing: GinkgoSpacing.sm,
                      runSpacing: GinkgoSpacing.xs,
                      children: [
                        if (share.canDownload)
                          const GinkgoBadge(
                            label: '可下载',
                            icon: CupertinoIcons.arrow_down_circle,
                          ),
                        if (share.canSave)
                          const GinkgoBadge(
                            label: '可另存',
                            icon: CupertinoIcons.folder_badge_plus,
                            color: GinkgoColors.statusSuccess,
                          ),
                        if (share.canUpload)
                          const GinkgoBadge(
                            label: '允许上传',
                            icon: CupertinoIcons.arrow_up_circle,
                            color: GinkgoColors.resourceBlue,
                          ),
                        if (share.expiresAt != null)
                          GinkgoBadge(
                            label: '有效期 ${share.expiresAt}',
                            icon: CupertinoIcons.clock,
                            color: GinkgoColors.statusInactive,
                          ),
                      ],
                    ),
                    const SizedBox(height: GinkgoSpacing.md),
                    Wrap(
                      spacing: GinkgoSpacing.sm,
                      runSpacing: GinkgoSpacing.sm,
                      children: [
                        if (share.canSave && widget.canSaveToPersonal)
                          GinkgoActionButton(
                            buttonKey: const Key('bhpan-share-save-root'),
                            label: '全部另存到我的云盘',
                            icon: CupertinoIcons.folder_badge_plus,
                            variant: GinkgoButtonVariant.primary,
                            compact: false,
                            onPressed: () => widget.onSaveShareRoot(share.root),
                          ),
                        if (share.canUpload && share.root.isFolder)
                          GinkgoActionButton(
                            buttonKey: const Key('bhpan-share-upload'),
                            label: '上传到此分享目录',
                            icon: CupertinoIcons.cloud_upload_fill,
                            variant: GinkgoButtonVariant.tinted,
                            compact: false,
                            onPressed:
                                widget.canUpload &&
                                    !controller.hasRunningTransfer
                                ? widget.onUploadToShare
                                : null,
                          ),
                      ],
                    ),
                    if (share.canSave && !widget.canSaveToPersonal) ...[
                      const SizedBox(height: GinkgoSpacing.xs),
                      Text(
                        '当前为 WebVPN 模式，暂不支持另存到个人文档库；请切回直连模式后操作。',
                        key: const Key('bhpan-share-save-webvpn-note'),
                        style: GinkgoTypography.footnote.copyWith(
                          color: secondaryColor,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (controller.shareBreadcrumbs.length > 1)
                Padding(
                  padding: GinkgoSpacing.edgeInsetsListTile,
                  child: BhpanBreadcrumbBar(
                    breadcrumbs: controller.shareBreadcrumbs,
                    keyPrefix: 'bhpan-share-crumb',
                    onSelect: controller.navigateShareBreadcrumb,
                    onNavigateUp: () => controller.navigateShareBreadcrumb(
                      controller.shareBreadcrumbs.length - 2,
                    ),
                  ),
                ),
              if (controller.loadingShare && controller.shareListing == null)
                const SectionFeedback(
                  loading: true,
                  label: '正在读取分享子目录',
                  hasData: false,
                )
              else if (controller.shareListing == null &&
                  controller.shareError != null)
                InlineStatusBanner(
                  key: const Key('bhpan-share-error'),
                  message: controller.shareError!,
                  isError: true,
                  onRetry: controller.loadingShare
                      ? null
                      : controller.refreshActiveShareFolder,
                )
              else if (controller.visibleShareItems.isEmpty)
                const AppleEmptyState(
                  icon: CupertinoIcons.folder,
                  title: '分享目录为空',
                  description: '当前文件夹中暂无可浏览的内容。',
                )
              else
                for (final item in controller.visibleShareItems)
                  BhpanItemTile(
                    item: item,
                    onTap: item.isFolder
                        ? () => controller.enterShareFolder(item)
                        : () => widget.onItemMore(item),
                    onMore: () => widget.onItemMore(item),
                  ),
            ],
          ),
        ],
      ],
    );
  }
}
