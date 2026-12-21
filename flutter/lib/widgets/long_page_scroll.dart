import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_button.dart';
import 'package:ginkgo_mirror/widgets/motion_widgets.dart';

/// Shared long-page navigation without rebuilding the list on each scroll tick.
/// A separate controller is required so nested horizontal grids stay independent.
class LongPageScroll extends StatelessWidget {
  const LongPageScroll({
    super.key,
    required this.controller,
    required this.child,
  });
  final ScrollController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      CupertinoScrollbar(
        controller: controller,
        thumbVisibility: AppleDesign.desktop(context),
        thickness: AppleDesign.desktop(context) ? 6 : 3,
        thicknessWhileDragging: 10,
        notificationPredicate: (notification) =>
            notification.metrics.axis == Axis.vertical &&
            notification.depth == 0,
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: child,
        ),
      ),
      Positioned(
        right: 20,
        bottom: MediaQuery.paddingOf(context).bottom + 80,
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final show =
                controller.hasClients &&
                controller.position.hasContentDimensions &&
                controller.offset >=
                    controller.position.viewportDimension * 1.5;
            return GinkgoStateSwitcher(
              duration: GinkgoMotion.micro,
              style: GinkgoSwitchStyle.scaleFade,
              alignment: Alignment.bottomRight,
              child: show
                  ? GinkgoActionButton(
                      key: const ValueKey('back-to-top-visible'),
                      buttonKey: const Key('page-back-to-top'),
                      label: '顶部',
                      icon: CupertinoIcons.arrow_up_to_line,
                      variant: GinkgoButtonVariant.subtle,
                      pill: true,
                      onPressed: () {
                        FocusManager.instance.primaryFocus?.unfocus();
                        if (MediaQuery.disableAnimationsOf(context) ||
                            controller.offset >
                                controller.position.viewportDimension * 4) {
                          controller.jumpTo(0);
                        } else {
                          controller.animateTo(
                            0,
                            duration: GinkgoMotion.resolve(
                              context,
                              GinkgoMotion.smooth,
                            ),
                            curve: GinkgoMotion.decelerate,
                          );
                        }
                      },
                    )
                  : const SizedBox.shrink(key: ValueKey('back-to-top-hidden')),
            );
          },
        ),
      ),
    ],
  );
}
