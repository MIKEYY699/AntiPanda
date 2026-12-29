import 'dart:io';

import 'package:directbite/app/data/models/address.dart';
import 'package:directbite/app/data/models/cart_models.dart';
import 'package:directbite/app/data/models/order.dart';
import 'package:directbite/app/data/models/restaurant.dart';
import 'package:directbite/app/data/repositories/demo_repository.dart';
import 'package:directbite/app/services/app_state_service.dart';
import 'package:directbite/app/services/cart_service.dart';
import 'package:directbite/app/services/order_service.dart';
import 'package:directbite/app/services/storage_service.dart';
import 'package:directbite/app/shared/sheets/add_address_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class _FakeRepository extends DemoRepository {
  @override
  Future<void> load({bool force = false}) async {
    restaurants.assignAll([_venue]);
    ready.value = true;
  }
}

final _venue = Restaurant.fromJson({
  'id': 'r1',
  'name': 'Test Grill',
  'slug': 'test-grill',
  'zones': ['Gulberg III', 'Cantt'],
});

CartLine _line(String id, {int quantity = 1, int? stock, String note = ''}) =>
    CartLine(
      lineId: id,
      itemId: 'd1',
      name: 'Burger',
      image: '',
      alt: '',
      basePrice: 100,
      modifiers: const [],
      quantity: quantity,
      instructions: note,
      stockLimit: stock,
    );

/// Test files run at the same time, so each needs its own storage folder.
final storageFolder = Directory.systemTemp
    .createTempSync('directbite_test')
    .path;

void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => storageFolder,
        );
  });
  tearDown(() => Get.reset());

  Future<void> storage(WidgetTester tester) => tester.runAsync(() async {
    await GetStorage.init();
    await GetStorage().erase();
    Get.put(StorageService());
  });

  test('reads the order ID from every kind of server reply', () {
    expect(OrderService.orderIdFrom('abc'), 'abc');
    expect(OrderService.orderIdFrom({'id': 'abc'}), 'abc');
    expect(OrderService.orderIdFrom({'order_id': 'abc'}), 'abc');
    expect(
      OrderService.orderIdFrom([
        {'id': 'abc'},
      ]),
      'abc',
    );
    for (final empty in [null, '', <dynamic>[], <String, dynamic>{}]) {
      expect(OrderService.orderIdFrom(empty), isNull);
    }
  });

  test('the delivery note reaches the restaurant', () {
    const address = AddressModel(
      id: 'a',
      label: 'Home',
      line: 'Street 1',
      area: 'Cantt',
      note: ' Green gate\nring the bell ',
    );
    expect(
      address.lineForRestaurant,
      'Street 1, Cantt (Note: Green gate ring the bell)',
    );
    expect(address.copyWith(note: ' ').lineForRestaurant, 'Street 1, Cantt');
  });

  test('chosen options appear in order history', () {
    expect(
      OrderItemRecord.optionsFrom([
        {'label': 'Large'},
        {'name': 'Cheese'},
        'No onions',
      ]),
      'Large · Cheese · No onions',
    );
    expect(OrderItemRecord.optionsFrom(null), '');
  });

  testWidgets('one dish cannot pass ten', (tester) async {
    await storage(tester);
    final cart = Get.put(CartService());
    cart.addLine(_venue, _line('a', quantity: 8));
    expect(
      cart.addLine(_venue, _line('b', quantity: 5)),
      CartAddOutcome.merged,
    );
    expect(cart.itemCount, 10);
    expect(cart.addLine(_venue, _line('c')), CartAddOutcome.limitReached);
    cart.updateQuantity('a', 11);
    expect(cart.itemCount, 10);
    cart.updateQuantity('a', 9);
    expect(cart.itemCount, 9);
  });

  testWidgets('low stock is shared by lines with different notes', (
    tester,
  ) async {
    await storage(tester);
    final cart = Get.put(CartService());
    cart.addLine(_venue, _line('a', quantity: 2, stock: 3));
    cart.addLine(_venue, _line('b', quantity: 2, stock: 3, note: 'spicy'));
    expect(cart.itemCount, 3);
    expect(
      cart.addLine(_venue, _line('c', stock: 3, note: 'mild')),
      CartAddOutcome.limitReached,
    );
    expect(cart.lines, hasLength(2));
  });

  testWidgets('only areas with delivery can be saved', (tester) async {
    await storage(tester);
    Get.put<DemoRepository>(_FakeRepository());
    final state = Get.put(AppStateService());
    tester.view.physicalSize = const Size(1200, 2600);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const GetMaterialApp(home: Scaffold(body: AddAddressSheet())),
    );
    await tester.pump();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Street 1');
    await tester.enterText(fields.at(1), 'Gulbarg');
    await tester.tap(find.text('Save address'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No restaurant delivers there'), findsOneWidget);
    expect(state.addresses, isEmpty);

    await tester.enterText(fields.at(1), 'gulb');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gulberg III'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save address'));
    await tester.pump();
    expect(state.addresses.single.area, 'Gulberg III');
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}
