import 'package:directbite/app/modules/auth/controllers/auth_controller.dart';
import 'package:directbite/app/modules/auth/views/auth_view.dart';
import 'package:directbite/app/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  tearDown(() => Get.reset());

  testWidgets('sign-in stays actionable when Supabase is unavailable', (
    tester,
  ) async {
    Get.put(AuthService());
    Get.put(AuthController());

    await tester.pumpWidget(const GetMaterialApp(home: AuthView()));
    await tester.pump();

    final signIn = find.widgetWithText(FilledButton, 'Sign in');
    expect(signIn, findsOneWidget);
    expect(tester.widget<FilledButton>(signIn).onPressed, isNotNull);

    await tester.enterText(find.byType(TextField).at(0), 'person@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'password123');
    await tester.ensureVisible(signIn);
    await tester.tap(signIn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('Add your Supabase URL'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });
}
