// Basic smoke test for the DirectBite app shell widgets.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:directbite/app/modules/shell/widgets/app_bottom_nav.dart';

void main() {
  testWidgets('Bottom nav renders tabs', (WidgetTester tester) async {
    var selected = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: AppBottomNav(
            currentIndex: selected,
            cartCount: 2,
            onTap: (i) => selected = i,
          ),
        ),
      ),
    );

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Browse'), findsOneWidget);
    expect(find.text('Cart'), findsOneWidget);
    expect(find.text('Orders'), findsOneWidget);
  });
}
