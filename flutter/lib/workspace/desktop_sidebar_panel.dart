import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart'
    show RenderAbstractViewport, ScrollCacheExtent;

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_icon_button.dart';
import 'package:ginkgo_mirror/widgets/motion_widgets.dart';
import 'package:ginkgo_mirror/workspace/desktop_workspace_sidebar.dart';
import 'package:ginkgo_mirror/workspace/workspace_catalog.dart';

/// Keeps section and scroll state independent of the destination navigators.
class DesktopSidebarPanel extends StatefulWidget {
  const DesktopSidebarPanel({
    super.key,
    required this.selected,
    required this.accountName,
    required this.isDemo,
    required this.collapsed,
    required this.onSelect,
    required this.onCollapse,
    required this.onSearch,
    this.onBack,
    this.onForward,
  });

  final String selected;
  final String? accountName;
  final bool isDemo;
  final bool collapsed;
  final ValueChanged<String> onSelect;
  final VoidCallback onCollapse;
  final VoidCallback onSearch;
  final VoidCallback? onBack, onForward;

  @override
  State<DesktopSidebarPanel> createState() => _DesktopSidebarPanelState();
}

class _DesktopSidebarPanelState extends State<DesktopSidebarPanel> {
  final _scroll = ScrollController();
  final _folded = <WorkspaceSection>{};
  final _groups = {
    for (final section in WorkspaceSection.values)
      section: sidebarDestinations(section),
  };
  late final _rows = {
    for (final group in _groups.values)
      for (final item in group) item.id: GlobalKey(),
  };
  String? _pending;

  @override
  void initState() {
    super.initState();
    _requestReveal();
  }

  @override
  void didUpdateWidget(DesktopSidebarPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) {
      _requestReveal();
    } else if (oldWidget.collapsed && !widget.collapsed && _pending != null) {
      _requestReveal();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _requestReveal() {
    final id = widget.selected;
    _pending = _rows.containsKey(id) ? id : null;
    if (_pending == null || widget.collapsed) return;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _reveal(id, _rows.length),
    );
  }

  // Search and in-page shortcuts can select an item outside the lazy list.
  // Seek by one viewport until the row mounts, then adjust by its actual
  // bounds. No fixed-height assumption for large text or folded groups.
  void _reveal(String id, int remaining) {
    if (!mounted || widget.collapsed || _pending != id || remaining <= 0) {
      return;
    }
    void retry() => WidgetsBinding.instance.addPostFrameCallback(
      (_) => _reveal(id, remaining - 1),
    );
    // At animation value zero the expanding panel is still detached.
    if (!_scroll.hasClients) return retry();
    final position = _scroll.position;
    final row = _rows[id]?.currentContext?.findRenderObject();
    if (row != null) {
      _pending = null;
      final viewport = RenderAbstractViewport.of(row);
      final top = viewport.getOffsetToReveal(row, 0).offset;
      final bottom = viewport.getOffsetToReveal(row, 1).offset;
      if (top >= position.pixels && bottom <= position.pixels) return;
      position.ensureVisible(
        row,
        alignment: top < position.pixels ? 0 : 1,
        duration: GinkgoMotion.resolve(context, GinkgoMotion.normal),
        curve: GinkgoMotion.glide,
      );
      return;
    }
    if (position.viewportDimension <= 0) return;
    var forward = true;
    for (final entry in _rows.entries) {
      if (entry.key == id) forward = false;
      if (entry.value.currentContext == null) continue;
      final distance = position.viewportDimension * (forward ? 1 : -1);
      final next = (position.pixels + distance).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      if (next == position.pixels) return;
      _scroll.jumpTo(next);
      return retry();
    }
  }

  void _toggle(WorkspaceSection section) => setState(() {
    if (!_folded.add(section)) _folded.remove(section);
  });

  Widget _list() => CupertinoScrollbar(
    controller: _scroll,
    thickness: GinkgoLayout.desktopScrollbarThickness,
    child: ListView(
      key: const PageStorageKey('desktop-sidebar-scroll'),
      controller: _scroll,
      scrollCacheExtent: const ScrollCacheExtent.pixels(
        GinkgoSpacing.touchTarget,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: GinkgoSpacing.sm,
        vertical: GinkgoSpacing.xs,
      ),
      children: [
        for (final group in _groups.entries) ...[
          workspaceSidebarSectionHeader(
            context,
            section: group.key,
            collapsed: _folded.contains(group.key),
            onToggle: () => _toggle(group.key),
          ),
          for (final item in group.value)
            GinkgoDisclosure(
              key: _rows[item.id],
              expanded:
                  widget.selected == item.id || !_folded.contains(group.key),
              builder: (context) => workspaceSidebarItem(
                context,
                destination: item,
                selected: widget.selected == item.id,
                onPressed: () => widget.onSelect(item.id),
              ),
            ),
        ],
      ],
    ),
  );

  Widget _panel() => RepaintBoundary(
    child: Container(
      width: GinkgoLayout.desktopSidebarWidth + GinkgoSpacing.hairline,
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          CupertinoColors.secondarySystemGroupedBackground
              .resolveFrom(context)
              .withValues(alpha: 0.60),
          CupertinoColors.systemGroupedBackground.resolveFrom(context),
        ),
        border: Border(
          right: BorderSide(
            width: GinkgoSpacing.hairline,
            color: CupertinoColors.separator.resolveFrom(context),
          ),
        ),
      ),
      child: SafeArea(
        key: const Key('desktop-sidebar'),
        child: Column(
          children: [
            if (GinkgoLayout.isDesktopPlatform(context))
              _WindowToolbar(
                back: widget.onBack,
                forward: widget.onForward,
                collapse: widget.onCollapse,
              ),
            workspaceBrandIdentity(
              context,
              accountName: widget.accountName,
              isDemo: widget.isDemo,
              onCollapseSidebar: GinkgoLayout.isDesktopPlatform(context)
                  ? null
                  : widget.onCollapse,
            ),
            workspaceSidebarSearchTrigger(context, onPressed: widget.onSearch),
            Expanded(child: _list()),
            workspaceSidebarFooter(
              context,
              isSelected: (id) => widget.selected == id,
              onSelect: widget.onSelect,
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final closed = widget.collapsed;
    final reduce =
        GinkgoMotion.isReducedMotion(context) ||
        !TickerMode.valuesOf(context).enabled;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: closed ? 0 : 1),
      duration: reduce ? Duration.zero : GinkgoMotion.standard,
      curve: GinkgoMotion.disclosure,
      child: ExcludeFocus(
        excluding: closed,
        child: ExcludeSemantics(
          excluding: closed,
          child: IgnorePointer(ignoring: closed, child: _panel()),
        ),
      ),
      builder: (context, value, child) {
        final width = reduce ? (closed ? 0.0 : 1.0) : value;
        if (width == 0) return const SizedBox.shrink();
        return ClipRect(
          child: Align(
            widthFactor: width,
            alignment: Alignment.centerRight,
            child: child,
          ),
        );
      },
    );
  }
}

class _WindowToolbar extends StatelessWidget {
  const _WindowToolbar({this.back, this.forward, required this.collapse});
  final VoidCallback? back, forward;
  final VoidCallback collapse;

  @override
  Widget build(BuildContext context) {
    final mac = defaultTargetPlatform == TargetPlatform.macOS;
    return Row(
      children: [
        if (mac) const Spacer(),
        GinkgoIconButton(
          buttonKey: const Key('desktop-history-back'),
          icon: CupertinoIcons.chevron_left,
          label: mac ? '上一模块 (⌘[)' : '上一模块 (Alt+←)',
          onPressed: back,
        ),
        GinkgoIconButton(
          buttonKey: const Key('desktop-history-forward'),
          icon: CupertinoIcons.chevron_right,
          label: mac ? '下一模块 (⌘])' : '下一模块 (Alt+→)',
          onPressed: forward,
        ),
        if (!mac) const Spacer(),
        GinkgoIconButton(
          buttonKey: const Key('desktop-sidebar-collapse'),
          icon: CupertinoIcons.sidebar_left,
          label: mac ? r'收起侧栏 (⌘\)' : r'收起侧栏 (Ctrl+\)',
          onPressed: collapse,
        ),
      ],
    );
  }
}
