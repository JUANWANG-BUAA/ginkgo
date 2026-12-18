import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_controller.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_widgets.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_visuals.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';

/// Received share link opener and isolated share folder browser.
class BhpanShareSection extends StatefulWidget {
  const BhpanShareSection({
    super.key,
    required this.controller,
    this.canSaveToPersonal = true,
    required this.onItemMore,
    required this.onSaveShareRoot,
    required this.onUploadToShare,
  });

  final BhpanController controller;
  final bool canSaveToPersonal;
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
    final accent = GinkgoColors.accent.resolveFrom(context);
    final share = controller.activeShare;
    final isDemo = controller.gateway?.isSyntheticDemo ?? false;
    final shareHost = controller.gateway?.shareHost ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppleSection(
          header: const Text('打开他人分享链接'),
          footer: const Text('可直接粘贴含分享链接和提取码的整段消息'),
          children: [
            Padding(
              padding: GinkgoSpacing.edgeInsetsCard,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CupertinoTextField(
                    key: const Key('bhpan-share-link-input'),
                    controller: _linkController,
                    placeholder: '粘贴分享链接、文案或标识',
                    style: GinkgoTypography.callout.copyWith(color: labelColor),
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
                  const SizedBox(height: GinkgoSpacing.sm),
                  CupertinoTextField(
                    key: const Key('bhpan-share-password-input'),
                    controller: _passwordController,
                    placeholder: controller.sharePasswordRequired
                        ? '请输入提取码（必填）'
                        : '提取码（可选）',
                    style: GinkgoTypography.callout.copyWith(color: labelColor),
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
                  const SizedBox(height: GinkgoSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: CupertinoButton.filled(
                          key: const Key('bhpan-share-open-button'),
                          minimumSize: const Size(
                            GinkgoSpacing.touchTarget,
                            GinkgoSpacing.touchTarget,
                          ),
                          onPressed: controller.loadingShare ? null : _open,
                          child: Text(
                            controller.loadingShare ? '正在打开…' : '打开分享',
                          ),
                        ),
                      ),
                      if (share != null) ...[
                        const SizedBox(width: GinkgoSpacing.sm),
                        CupertinoButton.tinted(
                          key: const Key('bhpan-share-close-button'),
                          minimumSize: const Size(
                            GinkgoSpacing.touchTarget,
                            GinkgoSpacing.touchTarget,
                          ),
                          onPressed: controller.closeActiveShare,
                          child: const Text('关闭'),
                        ),
                      ],
                    ],
                  ),
                  if (controller.shareError != null) ...[
                    const SizedBox(height: GinkgoSpacing.sm),
                    Text(
                      controller.shareError!,
                      key: const Key('bhpan-share-error'),
                      style: GinkgoTypography.footnote.copyWith(
                        color: GinkgoColors.statusDanger.resolveFrom(context),
                      ),
                    ),
                  ],
                  if (isDemo && shareHost.isNotEmpty) ...[
                    const SizedBox(height: GinkgoSpacing.md),
                    Text(
                      '仿真演示样例（点击即测）：',
                      style: GinkgoTypography.footnote.copyWith(
                        color: secondaryColor,
                      ),
                    ),
                    const SizedBox(height: GinkgoSpacing.xs),
                    Wrap(
                      spacing: GinkgoSpacing.sm,
                      runSpacing: GinkgoSpacing.xs,
                      children: [
                        CupertinoButton.tinted(
                          key: const Key('bhpan-share-sample-demo01'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: GinkgoSpacing.md,
                            vertical: GinkgoSpacing.xs,
                          ),
                          minimumSize: const Size(
                            GinkgoSpacing.touchTarget,
                            GinkgoSpacing.touchTarget,
                          ),
                          onPressed: () =>
                              _fillDemo('https://$shareHost/link/DEMO01'),
                          child: const Text('免密资料包'),
                        ),
                        CupertinoButton.tinted(
                          key: const Key('bhpan-share-sample-demo02'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: GinkgoSpacing.md,
                            vertical: GinkgoSpacing.xs,
                          ),
                          minimumSize: const Size(
                            GinkgoSpacing.touchTarget,
                            GinkgoSpacing.touchTarget,
                          ),
                          onPressed: () => _fillDemo(
                            '老师分享了作业目录：https://$shareHost/link/DEMO02 提取码：buaa',
                          ),
                          child: const Text('含提取码可上传'),
                        ),
                        CupertinoButton.tinted(
                          key: const Key('bhpan-share-sample-demo03'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: GinkgoSpacing.md,
                            vertical: GinkgoSpacing.xs,
                          ),
                          minimumSize: const Size(
                            GinkgoSpacing.touchTarget,
                            GinkgoSpacing.touchTarget,
                          ),
                          onPressed: () => _fillDemo('DEMO03'),
                          child: const Text('单文件分享'),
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
                            color: GinkgoColors.accent,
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
                          CupertinoButton.filled(
                            key: const Key('bhpan-share-save-root'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: GinkgoSpacing.md,
                              vertical: GinkgoSpacing.sm,
                            ),
                            minimumSize: const Size(
                              GinkgoSpacing.touchTarget,
                              GinkgoSpacing.touchTarget,
                            ),
                            onPressed: () => widget.onSaveShareRoot(share.root),
                            child: const Text('全部另存到我的云盘'),
                          ),
                        if (share.canUpload && share.root.isFolder)
                          CupertinoButton.tinted(
                            key: const Key('bhpan-share-upload'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: GinkgoSpacing.md,
                              vertical: GinkgoSpacing.sm,
                            ),
                            minimumSize: const Size(
                              GinkgoSpacing.touchTarget,
                              GinkgoSpacing.touchTarget,
                            ),
                            onPressed: controller.hasRunningTransfer
                                ? null
                                : widget.onUploadToShare,
                            child: const Text('上传到此分享目录'),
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
                  padding: GinkgoSpacing.edgeInsetsCard,
                  child: Wrap(
                    spacing: GinkgoSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (
                        var i = 0;
                        i < controller.shareBreadcrumbs.length;
                        i++
                      ) ...[
                        if (i > 0)
                          Icon(
                            CupertinoIcons.chevron_forward,
                            size: GinkgoSpacing.md,
                            color: secondaryColor,
                          ),
                        CupertinoButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: GinkgoSpacing.xs,
                          ),
                          minimumSize: const Size(
                            GinkgoSpacing.touchTarget,
                            GinkgoSpacing.touchTarget,
                          ),
                          onPressed: i == controller.shareBreadcrumbs.length - 1
                              ? null
                              : () => controller.navigateShareBreadcrumb(i),
                          child: Text(
                            controller.shareBreadcrumbs[i].name,
                            style: GinkgoTypography.footnote.copyWith(
                              color: i == controller.shareBreadcrumbs.length - 1
                                  ? labelColor
                                  : accent,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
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
