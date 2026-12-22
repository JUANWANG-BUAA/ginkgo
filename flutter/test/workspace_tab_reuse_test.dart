@Tags(['widget'])
library;

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/workspace/workspace_tab_transition.dart';

import 'workspace_tab_transition_test.dart' show phone;

void main() {
  testWidgets(
    'switches reuse visited tab builders until configuration changes',
    (tester) async {
      phone(tester);
      final tabs = CupertinoTabController();
      addTearDown(tabs.dispose);
      final builds = [0, 0, 0];
      Widget host(String session) => CupertinoApp(
        home: WorkspaceTabMotion(
          controller: tabs,
          child: WorkspaceTabScaffold(
            controller: tabs,
            tabBar: CupertinoTabBar(
              items: [
                for (int i = 0; i < 3; i++)
                  BottomNavigationBarItem(
                    icon: const Icon(CupertinoIcons.circle),
                    label: 'tab$i',
                  ),
              ],
            ),
            tabBuilder: (_, index) {
              builds[index]++;
              return Text('$session-$index');
            },
          ),
        ),
      );
      await tester.pumpWidget(host('first'));
      expect(builds, [1, 0, 0]);
      for (final i in [1, 2, 0, 2, 1]) {
        tabs.index = i;
        await tester.pumpAndSettle();
        expect(find.text('first-$i'), findsOneWidget);
      }
      expect(builds, [1, 1, 1]);
      await tester.pumpWidget(host('second'));
      await tester.pumpAndSettle();
      expect(builds, [2, 2, 2]);
      for (int i = 0; i < 3; i++) {
        expect(find.text('first-$i', skipOffstage: false), findsNothing);
        expect(find.text('second-$i', skipOffstage: false), findsOneWidget);
      }
    },
  );
}
