import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/features/network_account/network_account_visuals.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';
import 'package:ginkgo_mirror/widgets/status_chip.dart';

void main() {
  test('traffic byte parser and formatter normalize units cleanly', () {
    expect(parseTrafficBytesForChart('0'), 0.0);
    expect(parseTrafficBytesForChart('0G'), 0.0);
    expect(parseTrafficBytesForChart('1K'), 1024.0);
    expect(parseTrafficBytesForChart('2M'), 2 * 1024.0 * 1024.0);
    expect(
      parseTrafficBytesForChart('12.5G'),
      12.5 * 1024.0 * 1024.0 * 1024.0,
    );
    expect(parseTrafficBytesForChart('123'), isNull);
    expect(parseTrafficBytesForChart('0天'), isNull);
    expect(parseTrafficBytesForChart('-5G'), isNull);

    expect(formatTrafficDisplay('159.406G'), '159.4 GB');
    expect(formatTrafficDisplay('137.000G'), '137 GB');
    expect(formatTrafficDisplay('5.594G'), '5.59 GB');
    expect(formatTrafficDisplay('512M'), '512 MB');
    expect(formatTrafficDisplay('0'), '0 GB');
  });

  testWidgets(
    'metric_kit widgets adapt cleanly across dark mode, 320dp, and 1.8x text',
    (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 760),
            textScaler: TextScaler.linear(1.8),
            disableAnimations: true,
          ),
          child: ginkgoApp(
            brightness: Brightness.dark,
            home: CupertinoPageScaffold(
              child: ListView(
                children: [
                  const MetricHeroCard(
                    eyebrow: '校园网流量 · 学生',
                    trailing: SoftStatusTag(
                      label: '含 2 个套餐',
                      tone: StatusTone.neutral,
                    ),
                    primaryValue: '159.4 GB',
                    subtitle: '本月免费剩余 · 充裕',
                    visual: SemanticProgressBar(
                      ratio: 0.97,
                      semanticLabel: '免费流量剩余比例',
                      semanticValue: '97%',
                    ),
                    visualLeadingCaption: '免费剩余 97%',
                    visualTrailingCaption: '免费总额 165 GB',
                    breakdown: [
                      MetricBreakdownItem(label: '本月已用', value: '5.59 GB'),
                      MetricBreakdownItem(label: '免费剩余', value: '159.4 GB'),
                      MetricBreakdownItem(label: '余额可折算', value: '137 GB'),
                    ],
                  ),
                  CompactDistributionBar(
                    label: '2026-12',
                    fixedLabelWidth: 68,
                    fraction: 0.75,
                    trailing: '¥1,200.00',
                    selected: true,
                    onTap: () => tapped = true,
                  ),
                  InlineStatusBanner(
                    message: '刷新未成功，保留上次记录',
                    onRetry: () => tapped = true,
                  ),
                  const DataFreshnessFooter(text: '更新于 12:15'),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('159.4 GB'), findsWidgets);
      expect(find.text('含 2 个套餐'), findsOneWidget);
      expect(find.text('¥1,200.00'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('2026-12'));
      await tester.pump();
      expect(tapped, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CompactDistributionBar aligns trackless chart bars identically regardless of trailing width',
    (tester) async {
      await tester.pumpWidget(
        ginkgoApp(
          home: CupertinoPageScaffold(
            child: Builder(
              builder: (context) {
                final trailingWidth = measureDistributionColumnWidth(
                  context,
                  const ['¥645.00', '¥9,955.40'],
                  extraWidth: 19,
                );
                return Column(
                  children: [
                    for (final item in const [
                      ('bar-short', '2026-12', 0.5, '¥645.00'),
                      ('bar-long', '2026-11', 1.0, '¥9,955.40'),
                    ])
                      CompactDistributionBar(
                        label: item.$2,
                        fixedLabelWidth: 100,
                        fixedTrailingWidth: trailingWidth,
                        fraction: item.$3,
                        trailing: item.$4,
                        trailingAccessory: Icon(
                          CupertinoIcons.chevron_right,
                          key: ValueKey(item.$1),
                          size: 13,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final xShort = tester.getTopLeft(find.byKey(const ValueKey('bar-short'))).dx;
      final xLong = tester.getTopLeft(find.byKey(const ValueKey('bar-long'))).dx;
      expect(xShort, closeTo(xLong, 0.5));
      expect(
        tester.getTopLeft(find.text('¥645.00')).dx,
        greaterThan(tester.getTopLeft(find.text('¥9,955.40')).dx),
      );
    },
  );
}
