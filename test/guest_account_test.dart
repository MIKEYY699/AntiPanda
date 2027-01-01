import 'dart:io';

import 'package:directbite/app/data/models/order.dart';
import 'package:directbite/app/modules/orders/controllers/orders_controller.dart';
import 'package:directbite/app/modules/shell/controllers/shell_controller.dart';
import 'package:directbite/app/services/app_state_service.dart';
import 'package:directbite/app/services/auth_service.dart';
import 'package:directbite/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show User;

final storageFolder = Directory.systemTemp
    .createTempSync('directbite_test')
    .path;

class FakeAuth extends AuthService {
  int deleted = 0;

  @override
  Future<void> deleteAccount() async => deleted++;

  @override
  Future<void> signOut() async => user.value = null;
}

/// The Account page for someone who ordered without signing up.
void main() {
  tearDown(() => Get.reset());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<FakeAuth> open(WidgetTester tester, {required bool guest}) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => storageFolder,
        );
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await GetStorage.init();
      await GetStorage().erase();
      await tester.pumpWidget(const DirectBiteApp());
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump(const Duration(milliseconds: 500));
    final auth = FakeAuth();
    Get.replace<AuthService>(auth);
    auth.user.value = User(
      id: 'u1',
      appMetadata: const {},
      userMetadata: const {},
      aud: 'authenticated',
      createdAt: '2026-12-29T00:00:00Z',
      email: guest ? null : 'a@example.com',
      isAnonymous: guest,
    );
    Get.find<AppStateService>().customerName.value = 'Ayesha';
    Get.find<ShellController>().changeTab(ShellController.accountTab);
    await settle(tester);
    return auth;
  }

  Future<void> close(WidgetTester tester) async {
    // Lets the message at the bottom leave first.
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  }

  testWidgets('a guest can sign in or clear their details', (tester) async {
    final auth = await open(tester, guest: true);
    expect(find.text('Guest'), findsOneWidget);
    expect(find.text('Sign in or create account'), findsOneWidget);
    expect(find.text('Sign out'), findsNothing);
    expect(find.text('Delete account'), findsNothing);

    await tester.tap(find.text('Clear my details'));
    await settle(tester);
    await tester.tap(find.text('Clear details'));
    await settle(tester);

    expect(auth.deleted, 1);
    expect(auth.isSignedIn, isFalse);
    expect(Get.find<AppStateService>().customerName.value, '');
    expect(find.text('Guest'), findsNothing);
    expect(find.text('Account'), findsWidgets, reason: 'stays in the app');
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('nothing is deleted while an order is on the way', (
    tester,
  ) async {
    final auth = await open(tester, guest: true);
    Get.find<OrdersController>().remoteOrders.add(
      OrderRecord(
        reference: 'DB-1',
        serverOrderId: 'id-1',
        placedAt: DateTime.now(),
        restaurantName: 'Kitchen',
        restaurantSlug: 'kitchen',
        items: const [],
        subtotal: 900,
        discount: 0,
        delivery: 100,
        tax: 0,
        serviceFee: 0,
        total: 1000,
        payment: 'Cash on delivery',
        addressLabel: 'Home',
        addressLine: 'House 12',
        status: 'accepted',
      ),
    );
    await settle(tester);
    await tester.tap(find.text('Clear my details'));
    await settle(tester);
    expect(find.text('Clear details'), findsNothing);
    expect(find.textContaining('order on the way'), findsOneWidget);
    expect(auth.deleted, 0);
    await close(tester);
  });

  testWidgets('a real account keeps Sign out and Delete', (tester) async {
    await open(tester, guest: false);
    expect(find.text('Sign out'), findsOneWidget);
    expect(find.text('Delete account'), findsOneWidget);
    expect(find.text('Clear my details'), findsNothing);
    expect(find.text('Sign in or create account'), findsNothing);
    await close(tester);
  });
}
