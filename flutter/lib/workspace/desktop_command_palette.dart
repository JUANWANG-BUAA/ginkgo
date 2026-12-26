import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/motion_widgets.dart';
import 'package:ginkgo_mirror/workspace/service_search.dart';
import 'package:ginkgo_mirror/workspace/workspace_catalog.dart';

/// Opens a desktop command palette (`⌘K` / `Ctrl+K`) to jump directly to any
/// workspace destination by title, section, or search alias.
Future<void> showDesktopCommandPalette(
  BuildContext context, {
  required ValueChanged<String> onSelect,
}) => showGinkgoDesktopDialog<void>(
  context: context,
  barrierDismissible: true,
  barrierLabel: '关闭快速跳转',
  builder: (dialogContext) => _DesktopCommandPaletteDialog(
    onSelect: (id) {
      Navigator.of(dialogContext).pop();
      onSelect(id);
    },
  ),
);

class _PaletteEntry {
  const _PaletteEntry({
    required this.destination,
    required this.subtitle,
    required this.keywords,
  });

  final WorkspaceDestination destination;
  final String subtitle;
  final List<String> keywords;

  bool matches(String needle) {
    return destination.title.toLowerCase().contains(needle) ||
        destination.id.toLowerCase().contains(needle) ||
        subtitle.toLowerCase().contains(needle) ||
        keywords.any((word) => word.toLowerCase().contains(needle));
  }
}

class _DesktopCommandPaletteDialog extends StatefulWidget {
  const _DesktopCommandPaletteDialog({required this.onSelect});

  final ValueChanged<String> onSelect;

  @override
  State<_DesktopCommandPaletteDialog> createState() =>
      _DesktopCommandPaletteDialogState();
}

class _DesktopCommandPaletteDialogState
    extends State<_DesktopCommandPaletteDialog> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  static final _entries = _buildEntries();
  List<_PaletteEntry> _items = _entries;
  bool _closing = false;
  int _activeIndex = 0;

  static List<_PaletteEntry> _buildEntries() {
    final servicesById = {
      for (final item in searchableServices(workspaceDestinations))
        if (item.destination != null) item.destination!.id: item,
    };
    return [
      for (final destination in workspaceDestinations)
        if (destination.id != 'more')
          _PaletteEntry(
            destination: destination,
            subtitle: destination.section?.title ?? 'Ginkgo',
            keywords: servicesById[destination.id]?.aliases ?? const [],
          ),
    ];
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _filter(String value) {
    final query = value.trim().toLowerCase();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() {
      _activeIndex = 0;
      _items = query.isEmpty
          ? _entries
          : _entries
                .where((entry) => entry.matches(query))
                .toList(growable: false);
    });
  }

  bool get _composing => !_controller.value.composing.isCollapsed;

  void _moveSelection(int delta, double extent) {
    if (_items.isEmpty || _composing) return;
    setState(() => _activeIndex = (_activeIndex + delta) % _items.length);
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    final first = _activeIndex * extent;
    final last = first + extent + GinkgoSpacing.edgeInsetsFocusMargin.vertical;
    final bottom = position.pixels + position.viewportDimension;
    final target = first < position.pixels
        ? first
        : last > bottom
        ? last - position.viewportDimension
        : position.pixels;
    // Do not scroll through dozens of rows on wraparound.
    if (GinkgoMotion.isReducedMotion(context) ||
        (target - position.pixels).abs() >= position.viewportDimension) {
      position.jumpTo(target);
    } else if (target != position.pixels) {
      position.animateTo(
        target,
        duration: GinkgoMotion.micro,
        curve: GinkgoMotion.glide,
      );
    }
  }

  void _choose(_PaletteEntry entry) {
    if (_closing || ModalRoute.of(context)?.isCurrent != true) return;
    _closing = true;
    widget.onSelect(entry.destination.id);
  }

  void _activateCurrent() {
    if (_items.isNotEmpty && !_composing) _choose(_items[_activeIndex]);
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final scaled = MediaQuery.textScalerOf(context)
        .scale(GinkgoTypography.desktopBodySize);
    final extent = math.max(
      GinkgoSpacing.touchTarget,
      scaled * 1.6 + GinkgoSpacing.edgeInsetsDesktopPickerRow.vertical,
    );
    final accent = CupertinoTheme.of(context).primaryColor;
    final shortcutLabel = defaultTargetPlatform == TargetPlatform.macOS
        ? 'ESC 关闭'
        : 'Esc 关闭';
    return Center(
      child: Padding(
        padding: GinkgoSpacing.edgeInsetsCard,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: GinkgoLayout.desktopCommandPaletteMaxWidth,
            maxHeight: GinkgoLayout.desktopCommandPaletteMaxHeight,
          ),
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): () =>
                  Navigator.of(context).pop(),
              const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                  _moveSelection(1, extent),
              const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                  _moveSelection(-1, extent),
              const SingleActivator(LogicalKeyboardKey.enter): _activateCurrent,
              const SingleActivator(LogicalKeyboardKey.numpadEnter):
                  _activateCurrent,
            },
            child: ClipRSuperellipse(
              borderRadius: BorderRadius.circular(GinkgoRadii.panel),
              child: DecoratedBox(
                decoration: GinkgoSurfaceTokens.cardDecoration(
                  context,
                  radius: GinkgoRadii.panel,
                  elevated: true,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: GinkgoSpacing.edgeInsetsDesktopPickerHeader,
                      child: Row(
                        children: [
                          Expanded(
                            child: CupertinoSearchTextField(
                              key: const Key('desktop-command-palette-input'),
                              controller: _controller,
                              autofocus: true,
                              placeholder: '跳转到功能页面…',
                              onChanged: _filter,
                              onSubmitted: (_) => _activateCurrent(),
                            ),
                          ),
                          const SizedBox(width: GinkgoSpacing.sm),
                          Text(
                            shortcutLabel,
                            style: GinkgoTypography.caption2.copyWith(
                              color: CupertinoColors.tertiaryLabel.resolveFrom(
                                context,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      height: GinkgoSpacing.hairline,
                      color: GinkgoSurfaceTokens.dividerColor(context),
                    ),
                    Expanded(
                      child: items.isEmpty
                          ? Center(
                              child: Text(
                                '没有匹配的功能入口',
                                style: GinkgoTypography.desktopSubtitle
                                    .copyWith(
                                      color: CupertinoColors.secondaryLabel
                                          .resolveFrom(context),
                                    ),
                              ),
                            )
                          : ListView.builder(
                              controller: _scroll,
                              itemExtent: extent,
                              padding: GinkgoSpacing.edgeInsetsFocusMargin,
                              itemCount: items.length,
                              itemBuilder: (context, index) {
                                final entry = items[index];
                                final selected = index == _activeIndex;
                                return _PaletteRow(
                                  entry: entry,
                                  selected: selected,
                                  accent: accent,
                                  onHover: () {
                                    if (_activeIndex != index) {
                                      setState(() => _activeIndex = index);
                                    }
                                  },
                                  onTap: () => _choose(entry),
                                );
                              },
                            ),
                    ),
                    if (scaled <= GinkgoTypography.bodyCondensedSize * 1.3)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(
                              width: GinkgoSpacing.hairline,
                              color: GinkgoSurfaceTokens.dividerColor(context),
                            ),
                          ),
                        ),
                        child: Padding(
                          padding: GinkgoSpacing.edgeInsetsFocusMargin,
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  items.isEmpty
                                      ? '0 项'
                                      : '${_activeIndex + 1} / ${items.length} 项',
                                  style: GinkgoTypography.caption.copyWith(
                                    color: CupertinoColors.secondaryLabel
                                        .resolveFrom(context),
                                  ),
                                ),
                              ),
                              Text(
                                '↑ ↓  选择      回车  打开',
                                style: GinkgoTypography.caption.copyWith(
                                  color: CupertinoColors.secondaryLabel
                                      .resolveFrom(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PaletteRow extends StatelessWidget {
  const _PaletteRow({
    required this.entry,
    required this.selected,
    required this.accent,
    required this.onHover,
    required this.onTap,
  });

  final _PaletteEntry entry;
  final bool selected;
  final Color accent;
  final VoidCallback onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      // Keyboard scrolling can carry a row under a stationary pointer.
      onHover: (_) => onHover(),
      child: CupertinoButton(
        key: ValueKey('command-palette-${entry.destination.id}'),
        padding: EdgeInsets.zero,
        onPressed: onTap,
        child: AnimatedContainer(
          duration: GinkgoMotion.resolve(context, GinkgoMotion.micro),
          curve: GinkgoMotion.decelerate,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(GinkgoRadii.button),
            color: selected
                ? accent.withValues(alpha: 0.12)
                : CupertinoColors.systemBackground
                      .resolveFrom(context)
                      .withValues(alpha: 0),
          ),
          child: Padding(
            padding: GinkgoSpacing.edgeInsetsDesktopPickerRow,
            child: Row(
              children: [
                Icon(
                  entry.destination.icon,
                  size: GinkgoIconTokens.glyphMd,
                  color: selected
                      ? accent
                      : CupertinoColors.secondaryLabel.resolveFrom(context),
                ),
                const SizedBox(width: GinkgoSpacing.md),
                Expanded(
                  child: Text(
                    entry.destination.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GinkgoTypography.desktopBody.copyWith(
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: selected
                          ? accent
                          : CupertinoColors.label.resolveFrom(context),
                    ),
                  ),
                ),
                if (MediaQuery.textScalerOf(context).scale(1) <= 1.45)
                  Text(
                    entry.subtitle,
                    style: GinkgoTypography.caption2.copyWith(
                      color: CupertinoColors.secondaryLabel.resolveFrom(
                        context,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
