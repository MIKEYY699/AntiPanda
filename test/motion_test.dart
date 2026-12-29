import 'package:directbite/app/core/widgets/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget page(Widget child, {bool still = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: still),
      child: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );

  testWidgets('an amount counts to the exact new text', (tester) async {
    await tester.pumpWidget(page(const LiveText('Rs 1,200')));
    expect(find.text('Rs 1,200'), findsOneWidget);
    await tester.pumpWidget(page(const LiveText('Rs 12,450')));
    await tester.pump(const Duration(milliseconds: 100));
    final shown = tester.widget<Text>(find.byType(Text)).data!;
    final value = int.parse(shown.replaceAll(RegExp(r'\D'), ''));
    expect(value, inExclusiveRange(1200, 12450));
    await tester.pumpAndSettle();
    expect(find.text('Rs 12,450'), findsOneWidget);
    expect(find.byType(Text), findsOneWidget);
  });

  testWidgets('words and small numbers fade over', (tester) async {
    await tester.pumpWidget(page(const LiveText('2')));
    await tester.pumpWidget(page(const LiveText('3')));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    await tester.pumpWidget(page(const LiveText('Free')));
    await tester.pumpAndSettle();
    expect(find.text('Free'), findsOneWidget);
    expect(find.byType(Text), findsOneWidget);
  });

  testWidgets('cards open, close and can return halfway', (tester) async {
    Widget cards(List<String> names, {bool still = false}) => page(
      still: still,
      LiveColumn(
        children: [
          for (final name in names)
            SizedBox(key: ValueKey(name), height: 100, child: Text(name)),
        ],
      ),
    );
    double height() => tester.getSize(find.byType(LiveColumn)).height;

    await tester.pumpWidget(cards(['a', 'b', 'c']));
    await tester.pumpAndSettle();
    expect(height(), 300);
    await tester.pumpWidget(cards(['a', 'c']));
    await tester.pump(const Duration(milliseconds: 160));
    expect(height(), inExclusiveRange(200, 300));
    await tester.pumpWidget(cards(['a', 'b', 'c', 'd']));
    await tester.pumpAndSettle();
    expect(height(), 400);
    await tester.pumpWidget(cards(['d']));
    await tester.pumpAndSettle();
    expect(find.byType(Text), findsOneWidget);
    expect(height(), 100);
  });

  testWidgets('with Reduce Motion everything is there at once', (tester) async {
    Widget all(String text, List<int> cards) => page(
      still: true,
      Column(
        children: [
          LiveText(text, countUp: true),
          LiveColumn(
            children: [
              for (final card in cards)
                SizedBox(
                  key: ValueKey(card),
                  height: 50,
                  child: Text('#$card'),
                ),
            ],
          ),
        ],
      ),
    );
    await tester.pumpWidget(all('Rs 900', [1, 2]));
    expect(find.text('Rs 900'), findsOneWidget);
    await tester.pumpWidget(all('Rs 100', [2, 3]));
    await tester.pump();
    await tester.pump();
    expect(find.text('Rs 100'), findsOneWidget);
    expect(find.text('#1'), findsNothing);
    expect(tester.getSize(find.byType(LiveColumn)).height, 100);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
