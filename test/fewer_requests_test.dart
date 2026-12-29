import 'dart:io';

import 'package:directbite/app/data/models/order.dart';
import 'package:directbite/app/data/repositories/demo_repository.dart';
import 'package:directbite/app/modules/order/controllers/order_controller.dart';
import 'package:directbite/app/modules/orders/controllers/orders_controller.dart';
import 'package:directbite/app/routes/app_routes.dart';
import 'package:directbite/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

/// Test files run at the same time, so each needs its own storage folder.
final storageFolder = Directory.systemTemp
    .createTempSync('directbite_test')
    .path;

OrderRecord _order(String status, DateTime placedAt, {String? id = 'o1'}) =>
    OrderRecord(
      reference: 'DB-1',
      serverOrderId: id,
      placedAt: placedAt,
      restaurantName: 'Test Grill',
      restaurantSlug: 'test-grill',
      items: const [],
      subtotal: 900,
      discount: 0,
      delivery: 100,
      tax: 0,
      serviceFee: 0,
      total: 1000,
      payment: 'Cash on delivery',
      addressLabel: 'Home',
      addressLine: 'House 1',
      status: status,
    );

void main() {
  tearDown(() => Get.reset());

  test('the app only keeps asking about orders that can still change', () {
    final now = DateTime(2026, 12, 29, 20);
    bool watches(OrderRecord order) =>
        OrdersController.needsWatching(order, now: now);
    final recent = now.subtract(const Duration(hours: 1));
    expect(watches(_order('placed', recent)), isTrue);
    expect(watches(_order('on_the_way', recent)), isTrue);
    expect(watches(_order('delivered', recent)), isFalse);
    expect(watches(_order('cancelled', recent)), isFalse);
    expect(watches(_order('placed', recent, id: null)), isFalse);
    expect(
      watches(_order('placed', now.subtract(const Duration(days: 2)))),
      isFalse,
    );
  });

  test('only changed rows are replaced', () {
    Map<String, dynamic> dish(String id, int? place, [String name = '']) => {
      'id': id,
      'sort_order': place,
      'name': name,
    };
    List<String> merge(Set<String> ids, List<Map<String, dynamic>> fresh) =>
        DemoRepository.mergeRows(
          'menu_items',
          [dish('b', 1), dish('a', 1), dish('c', 2), dish('d', null)],
          ids,
          fresh,
        ).map((row) => '${row['id']}${row['name']}').toList();

    expect(merge({'a'}, [dish('a', 1, '!')]), ['b', 'a!', 'c', 'd']);
    expect(merge({'a'}, [dish('a', 9)]), ['b', 'c', 'a', 'd']);
    expect(merge({'c'}, []), ['b', 'a', 'd']);
    expect(merge({'new'}, [dish('new', 0)]), ['new', 'b', 'a', 'c', 'd']);
  });

  test('restaurants stay in the admin order', () {
    Map<String, dynamic> place(String id, int priority, String created) => {
      'id': id,
      'priority': priority,
      'created_at': created,
      'sort_order': 0,
    };
    final rows = DemoRepository.mergeRows(
      'restaurants',
      [place('a', 5, '2026-01-02'), place('b', 5, '2026-01-03')],
      {'b', 'c'},
      [place('b', 9, '2026-01-03'), place('c', 5, '2026-01-01')],
    );
    expect(rows.map((row) => row['id']), ['b', 'c', 'a']);
  });

  testWidgets('the confirmation page follows the order list', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => storageFolder,
        );
    await tester.runAsync(() async {
      await GetStorage.init();
      await GetStorage().erase();
      await tester.pumpWidget(const DirectBiteApp());
    });
    await tester.pump(const Duration(milliseconds: 500));
    final now = DateTime.now();
    Get.toNamed(AppRoutes.orderSuccess, arguments: _order('placed', now));
    await tester.pump(const Duration(milliseconds: 500));
    final page = Get.find<OrderController>();
    expect(page.status.value, 'placed');

    Get.find<OrdersController>().remoteOrders.assignAll([
      _order('preparing', now),
    ]);
    await tester.pump();
    expect(page.status.value, 'preparing');

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  });
}
