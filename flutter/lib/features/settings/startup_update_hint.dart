import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/diagnostic_log.dart';
import 'package:ginkgo_mirror/application/startup_update_controller.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';

import 'maintenance_pages.dart';

/// Same quiet hint posture as diagnostics, but a separate informational state.
/// The diagnostic hint has priority; this one waits instead of covering it.
class StartupUpdateHint extends StatefulWidget {
  const StartupUpdateHint({
    super.key,
    required this.controller,
    required this.child,
  });
  final StartupUpdateController controller;
  final Widget child;

  @override
  State<StartupUpdateHint> createState() => _StartupUpdateHintState();
}

class _StartupUpdateHintState extends State<StartupUpdateHint>
    with WidgetsBindingObserver {
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() => _foreground = state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _view() {
    final controller = widget.controller;
    controller.dismiss();
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => SoftwareUpdatePage(
          service: controller.service,
          initialVersion: controller.installed,
          initialResult: controller.result,
          initialCheckedAt: controller.checkedAt,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.controller, DiagnosticLog.shared]),
    builder: (context, _) {
      final controller = widget.controller;
      final show =
          _foreground &&
          controller.visible &&
          DiagnosticLog.shared.current == null &&
          (ModalRoute.of(context)?.isCurrent ?? true);
      return Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (show)
            Positioned(
              left: 16,
              right: 16,
              bottom: MediaQuery.viewInsetsOf(context).bottom + 72,
              child: SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Semantics(
                      key: const Key('startup-update-hint'),
                      liveRegion: true,
                      child: Container(
                        padding: const EdgeInsets.all(GinkgoSpacing.md),
                        decoration: BoxDecoration(
                          color: CupertinoColors
                              .secondarySystemGroupedBackground
                              .resolveFrom(context),
                          border: Border.all(
                            color: CupertinoColors.separator.resolveFrom(
                              context,
                            ),
                          ),
                          borderRadius: BorderRadius.circular(GinkgoRadii.panel),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '发现新版本',
                              style: GinkgoTypography.headline.copyWith(
                                color: CupertinoColors.label.resolveFrom(
                                  context,
                                ),
                              ),
                            ),
                            const SizedBox(height: GinkgoSpacing.xs),
                            Text(
                              'Ginkgo ${controller.result!.latest}',
                              style: GinkgoTypography.footnote.copyWith(
                                color: CupertinoColors.secondaryLabel
                                    .resolveFrom(context),
                              ),
                            ),
                            const SizedBox(height: GinkgoSpacing.xs),
                            Wrap(
                              spacing: GinkgoSpacing.md,
                              children: [
                                CupertinoButton(
                                  key: const Key('startup-update-view'),
                                  padding: GinkgoSpacing.edgeInsetsPickerAction,
                                  minimumSize: const Size(48, 48),
                                  onPressed: _view,
                                  child: Text(
                                    '查看更新',
                                    style: TextStyle(
                                      color: CupertinoColors.label.resolveFrom(
                                        context,
                                      ),
                                    ),
                                  ),
                                ),
                                CupertinoButton(
                                  key: const Key('startup-update-dismiss'),
                                  padding: GinkgoSpacing.edgeInsetsPickerAction,
                                  minimumSize: const Size(48, 48),
                                  onPressed: controller.dismiss,
                                  child: Text(
                                    '稍后',
                                    style: TextStyle(
                                      color: CupertinoColors.label.resolveFrom(
                                        context,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}
