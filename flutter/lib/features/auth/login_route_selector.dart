import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/design/tokens/spacing.dart';
import 'package:ginkgo_mirror/design/tokens/typography.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';

/// Persistent network-route choice shown on the login page.
class LoginRouteSelector extends StatelessWidget {
  const LoginRouteSelector({
    super.key,
    required this.route,
    required this.onChanged,
  });

  final RouteChoice route;
  final ValueChanged<RouteChoice>? onChanged;

  static String _labelFor(RouteChoice choice) => switch (choice) {
    RouteChoice.automatic => '自动',
    RouteChoice.direct => '仅直连',
    RouteChoice.webVpn => '仅 WebVPN',
  };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: GinkgoSpacing.edgeInsetsCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '网络路线',
            style: GinkgoTypography.footnote.copyWith(
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
          const SizedBox(height: GinkgoSpacing.sm),
          LayoutBuilder(
            builder: (context, constraints) {
              final expanded =
                  constraints.maxWidth /
                      MediaQuery.textScalerOf(context).scale(1) <
                  300;
              if (expanded) {
                return Column(
                  children: [
                    for (final choice in RouteChoice.values)
                      Semantics(
                        selected: route == choice,
                        child: CupertinoButton(
                          minimumSize: const Size(48, 48),
                          padding: GinkgoSpacing.edgeInsetsListTile,
                          onPressed: onChanged == null
                              ? null
                              : () => onChanged!(choice),
                          child: Row(
                            children: [
                              Expanded(child: Text(_labelFor(choice))),
                              if (route == choice)
                                const Icon(CupertinoIcons.checkmark_alt),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              }
              return GinkgoSegmentedControl<RouteChoice>(
                title: '网络路线',
                groupValue: route,
                values: RouteChoice.values,
                label: _labelFor,
                enabled: onChanged != null,
                onChanged: (value) => onChanged?.call(value),
              );
            },
          ),
        ],
      ),
    );
  }
}
