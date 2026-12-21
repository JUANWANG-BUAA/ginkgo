import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:ginkgo_mirror/application/safe_change_notifier.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/motion_widgets.dart';

/// Attached to each tab's first route, so detail routes and dialogs retain
/// their own back behavior. The exit window never survives leaving the tab.
class WorkspaceBackController extends SafeChangeNotifier
    with WidgetsBindingObserver {
  WorkspaceBackController() {
    WidgetsBinding.instance.addObserver(this);
  }

  Timer? _exitWindow;
  bool get exitArmed => _exitWindow?.isActive ?? false;

  void disarm() {
    final wasArmed = _exitWindow != null;
    _exitWindow?.cancel();
    _exitWindow = null;
    if (wasArmed) notifyListeners();
  }

  void back({required bool atWorkspace, required VoidCallback goToWorkspace}) {
    if (!atWorkspace) {
      disarm();
      goToWorkspace();
    } else if (exitArmed) {
      disarm();
      SystemNavigator.pop();
    } else {
      _exitWindow = Timer(const Duration(seconds: 2), () {
        disarm();
      });
      notifyListeners();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) disarm();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _exitWindow?.cancel();
    super.dispose();
  }
}

class WorkspaceBackHint extends StatelessWidget {
  const WorkspaceBackHint({super.key, required this.controller});
  final WorkspaceBackController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Positioned(
      bottom: MediaQuery.paddingOf(context).bottom + 72,
      left: 32,
      right: 32,
      child: IgnorePointer(
        child: Center(
          child: GinkgoReveal(
            visible: controller.exitArmed,
            duration: GinkgoMotion.micro,
            alignment: Alignment.bottomCenter,
            child: controller.exitArmed
                ? Semantics(
                    liveRegion: true,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: CupertinoColors.secondarySystemGroupedBackground
                            .resolveFrom(context),
                        borderRadius: BorderRadius.circular(GinkgoRadii.group),
                        border: Border.all(
                          color: CupertinoColors.separator.resolveFrom(context),
                          width: GinkgoSpacing.hairline,
                        ),
                        boxShadow: GinkgoElevation.md,
                      ),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: GinkgoSpacing.lg,
                          vertical: GinkgoSpacing.inset,
                        ),
                        child: Text('再返回一次退出 Ginkgo'),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ),
    ),
  );
}

Widget guardWorkspaceBack({
  required Widget child,
  required VoidCallback onBack,
}) => defaultTargetPlatform == TargetPlatform.android
    ? PopScope<void>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) onBack();
        },
        child: child,
      )
    : child;
