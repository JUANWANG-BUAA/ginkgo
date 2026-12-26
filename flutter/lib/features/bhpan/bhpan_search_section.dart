import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/bhpan.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_controller.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_result_rows.dart';
import 'package:ginkgo_mirror/features/bhpan/bhpan_search_controller.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';

/// Full-disk & folder-scoped file search tab (`ecosearch/v1/file-search`).
class BhpanSearchSection extends StatefulWidget {
  const BhpanSearchSection({
    super.key,
    required this.controller,
    required this.rows,
  });

  final BhpanController controller;
  final BhpanResultRows rows;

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
    final clamped = BhpanSearchController.normalizeQuery(value);
    _queryController.text = clamped;
    widget.controller.runSearch(clamped);
  }

  void _changeScope(bool scoped) {
    widget.controller.setSearchInCurrentFolder(scoped);
    _submit(_queryController.text);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final result = controller.searchResult;
    final currentFolder = controller.currentFolder;
    final missingFolder =
        controller.searchInCurrentFolder && currentFolder == null;
    final failed = controller.searchFailure != null;
    final hasFeedback = controller.searching || failed;
    final isDemo = controller.gateway?.isSyntheticDemo ?? false;
    final searchField = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: GinkgoSpacing.touchTarget),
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
    );
    final submitButton = GinkgoActionButton(
      buttonKey: const Key('bhpan-search-submit'),
      label: '搜索',
      icon: CupertinoIcons.search,
      variant: GinkgoButtonVariant.primary,
      compact: false,
      busy: controller.searching,
      onPressed: () => _submit(_queryController.text),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppleSection(
          header: const Text('跨目录检索'),
          footer: const Text('按文件名检索个人与共享文档库，支持限定当前目录。'),
          children: [
            Padding(
              padding: GinkgoSpacing.edgeInsetsCard,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final stacked =
                          constraints.maxWidth < 300 ||
                          MediaQuery.textScalerOf(context).scale(1) > 1.35;
                      if (stacked) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            searchField,
                            const SizedBox(height: GinkgoSpacing.sm),
                            submitButton,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: searchField),
                          const SizedBox(width: GinkgoSpacing.sm),
                          submitButton,
                        ],
                      );
                    },
                  ),
                  if (isDemo) ...[
                    const SizedBox(height: GinkgoSpacing.sm),
                    Wrap(
                      spacing: GinkgoSpacing.sm,
                      runSpacing: GinkgoSpacing.xs,
                      children: [
                        for (final sample in const ['pdf', '复习', '风洞'])
                          GinkgoActionButton(
                            key: ValueKey('bhpan-search-sample-$sample'),
                            label: '试搜：$sample',
                            icon: CupertinoIcons.search,
                            pill: true,
                            variant: GinkgoButtonVariant.tinted,
                            onPressed: () => _submit(sample),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (currentFolder != null || controller.searchInCurrentFolder)
              AppleListTile(
                title: const Text('仅在当前目录搜索'),
                subtitle: Text(
                  currentFolder == null
                      ? '当前目录不可用，可关闭此选项后全盘搜索'
                      : '当前目录：${currentFolder.name}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => _changeScope(!controller.searchInCurrentFolder),
                trailing: Semantics(
                  label: '仅在当前目录搜索',
                  child: CupertinoSwitch(
                    key: const Key('bhpan-search-scope-switch'),
                    value: controller.searchInCurrentFolder,
                    onChanged: _changeScope,
                  ),
                ),
              ),
          ],
        ),
        AppleSection(
          header: Text(result == null ? '检索结果' : '检索结果（命中 ${result.total} 项）'),
          footer: result != null && result.hasMore
              ? Text('当前仅显示 ${result.hits.length} 项，可缩小范围或细化关键词。')
              : null,
          children: [
            if (controller.searching)
              SectionFeedback(
                key: const Key('bhpan-search-loading'),
                loading: true,
                label: '正在检索云盘文件',
                hasData: result != null,
              )
            else if (failed)
              SectionFeedback(
                key: const Key('bhpan-search-error'),
                loading: false,
                label: '全盘搜索',
                hasData: result != null,
                error: missingFolder
                    ? '请先选择搜索目录'
                    : bhpanFailureMessage(controller.searchFailure!),
                onRetry: () => _submit(_queryController.text),
              ),
            if (!hasFeedback && result == null)
              const AppleEmptyState(
                key: Key('bhpan-search-idle'),
                icon: CupertinoIcons.search,
                title: '输入关键词开始搜索',
                description: '支持按文件名跨目录查找课件、试卷与实验报告。',
              )
            else if (!hasFeedback &&
                result != null &&
                result.hits.isEmpty &&
                !result.hasMore)
              const AppleEmptyState(
                key: Key('bhpan-search-empty'),
                icon: CupertinoIcons.doc_text_search,
                title: '未找到匹配文件',
                description: '可尝试更短的关键词，或关闭“仅在当前目录搜索”。',
              )
            else
              ...widget.rows.inline,
          ],
        ),
      ],
    );
  }
}
