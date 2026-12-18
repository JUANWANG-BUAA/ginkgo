import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_controller.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_widgets.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';

/// Full-disk & folder-scoped file search tab (`ecosearch/v1/file-search`).
class BhpanSearchSection extends StatefulWidget {
  const BhpanSearchSection({
    super.key,
    required this.controller,
    required this.onItemMore,
  });

  final BhpanController controller;
  final ValueChanged<BhpanItem> onItemMore;

  @override
  State<BhpanSearchSection> createState() => _BhpanSearchSectionState();
}

class _BhpanSearchSectionState extends State<BhpanSearchSection> {
  late final TextEditingController _queryController;

  @override
  void initState() {
    super.initState();
    _queryController = TextEditingController(
      text: widget.controller.searchQuery,
    );
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  void _submit(String value) {
    _queryController.text = value;
    widget.controller.runSearch(value);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final labelColor = CupertinoColors.label.resolveFrom(context);
    final secondaryColor = CupertinoColors.secondaryLabel.resolveFrom(context);
    final result = controller.searchResult;
    final currentFolder = controller.currentFolder;
    final isDemo = controller.gateway?.isSyntheticDemo ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppleSection(
          header: const Text('跨目录检索'),
          footer: const Text('按文件名检索个人与共享文档库，支持限定当前目录'),
          children: [
            Padding(
              padding: GinkgoSpacing.edgeInsetsCard,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: CupertinoSearchTextField(
                          key: const Key('bhpan-search-input'),
                          controller: _queryController,
                          placeholder: '按文件名搜索',
                          onSubmitted: _submit,
                          onSuffixTap: () {
                            _queryController.clear();
                            controller.runSearch('');
                          },
                        ),
                      ),
                      const SizedBox(width: GinkgoSpacing.sm),
                      CupertinoButton.filled(
                        key: const Key('bhpan-search-submit'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: GinkgoSpacing.md,
                        ),
                        minimumSize: const Size(
                          GinkgoSpacing.touchTarget,
                          GinkgoSpacing.touchTarget,
                        ),
                        onPressed: controller.searching
                            ? null
                            : () => _submit(_queryController.text),
                        child: const Text('搜索'),
                      ),
                    ],
                  ),
                  if (currentFolder != null) ...[
                    const SizedBox(height: GinkgoSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '仅在当前目录搜索',
                                style: GinkgoTypography.callout.copyWith(
                                  color: labelColor,
                                ),
                              ),
                              Text(
                                '当前目录：${currentFolder.name}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GinkgoTypography.footnote.copyWith(
                                  color: secondaryColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Semantics(
                          label: '仅在当前目录搜索',
                          child: CupertinoSwitch(
                            key: const Key('bhpan-search-scope-switch'),
                            value: controller.searchInCurrentFolder,
                            onChanged: (value) {
                              controller.setSearchInCurrentFolder(value);
                              if (_queryController.text.trim().isNotEmpty) {
                                controller.runSearch(_queryController.text);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (isDemo) ...[
                    const SizedBox(height: GinkgoSpacing.sm),
                    Wrap(
                      spacing: GinkgoSpacing.sm,
                      runSpacing: GinkgoSpacing.xs,
                      children: [
                        for (final sample in const ['pdf', '复习', '风洞'])
                          CupertinoButton.tinted(
                            key: ValueKey('bhpan-search-sample-$sample'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: GinkgoSpacing.md,
                              vertical: GinkgoSpacing.xs,
                            ),
                            minimumSize: const Size(
                              GinkgoSpacing.touchTarget,
                              GinkgoSpacing.touchTarget,
                            ),
                            onPressed: () => _submit(sample),
                            child: Text('试搜：$sample'),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        AppleSection(
          header: Text(
            result == null ? '检索结果' : '检索结果（命中 ${result.total} 项）',
          ),
          children: [
            if (controller.searching)
              const SectionFeedback(
                key: Key('bhpan-search-loading'),
                loading: true,
                label: '正在检索云盘文件',
                hasData: false,
              )
            else if (controller.searchFailure != null)
              SectionFeedback(
                key: const Key('bhpan-search-error'),
                loading: false,
                label: '全盘搜索',
                hasData: false,
                error: bhpanFailureMessage(controller.searchFailure!),
                onRetry: () => controller.runSearch(_queryController.text),
              )
            else if (result == null)
              const AppleEmptyState(
                key: Key('bhpan-search-idle'),
                icon: CupertinoIcons.search,
                title: '输入关键词开始搜索',
                description: '支持按文件名跨目录查找课件、试卷与实验报告。',
              )
            else if (result.hits.isEmpty)
              const AppleEmptyState(
                key: Key('bhpan-search-empty'),
                icon: CupertinoIcons.doc_text_search,
                title: '未找到匹配文件',
                description: '可尝试更短的关键词，或关闭“仅在当前目录搜索”。',
              )
            else
              for (final hit in result.hits)
                BhpanItemTile(
                  item: hit.item,
                  subtitleOverride:
                      '${hit.parentPath} · '
                      '${hit.item.isFolder ? '文件夹' : formatBhpanBytes(hit.item.sizeBytes ?? 0)}'
                      '${hit.item.canSendToCloudPrint ? ' · 可直印' : ''}',
                  onTap: () => widget.onItemMore(hit.item),
                  onMore: () => widget.onItemMore(hit.item),
                ),
          ],
        ),
      ],
    );
  }
}
