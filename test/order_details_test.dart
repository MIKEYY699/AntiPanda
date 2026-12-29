import 'package:directbite/app/core/widgets/map_picker.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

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

  testWidgets('an address outside the town cannot be saved', (tester) async {
    await storage(tester);
    Get.put<DemoRepository>(_FakeRepository());
    final state = Get.put(AppStateService());
    MapPicker.showStreets = false;
    tester.view.physicalSize = const Size(1200, 2600);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const GetMaterialApp(home: Scaffold(body: AddAddressSheet())),
    );
    await tester.pump();
    await tester.enterText(find.byType(TextFormField).at(0), 'Street 1');
    await tester.tap(find.text('Save address'));
    await tester.pumpAndSettle();
    expect(find.text('Mark the place on the map.'), findsOneWidget);
    expect(state.addresses, isEmpty);

    await tester.tap(find.text('Mark on the map'));
    await tester.pumpAndSettle();
    bool canUse() =>
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Use this place'),
            )
            .onPressed !=
        null;
    // Not the middle of the town just because the map opens there.
    expect(canUse(), isFalse);

    // Someone in Gujranwala, then without permission, then at home.
    MapPicker.locate = () async => const LatLng(32.1877, 74.1945);
    await tester.tap(find.text('Use my location'));
    await tester.pumpAndSettle();
    expect(find.textContaining('You are outside'), findsOneWidget);
    expect(canUse(), isFalse);
    MapPicker.locate = () async => throw const LocationProblem('Not allowed');
    await tester.tap(find.text('Use my location'));
    await tester.pumpAndSettle();
    expect(find.text('Not allowed'), findsOneWidget);

    await tester.drag(find.byType(FlutterMap), const Offset(-100, 0));
    await tester.pumpAndSettle();
    expect(canUse(), isTrue);
    for (var i = 0; i < 6; i++) {
      await tester.drag(find.byType(FlutterMap), const Offset(-380, 0));
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('This is outside'), findsOneWidget);
    expect(canUse(), isFalse);

    MapPicker.locate = () async => const LatLng(32.135, 74.012);
    await tester.tap(find.text('Use my location'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use this place'));
    await tester.pumpAndSettle();
    expect(find.text('Marked on the map'), findsOneWidget);
    await tester.tap(find.text('Save address'));
    await tester.pump();
    final saved = state.addresses.single;
    expect(saved.fullLine, 'Street 1, Qila Didar Singh');
    expect(saved.place!.latitude, closeTo(32.135, 0.0001));
    expect(saved.place!.longitude, closeTo(74.012, 0.0001));
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}
