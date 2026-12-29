import 'dart:io';

import 'package:directbite/app/data/models/cart_models.dart';
import 'package:directbite/app/data/models/menu_models.dart';
import 'package:directbite/app/data/models/restaurant.dart';
import 'package:directbite/app/data/repositories/demo_repository.dart';
import 'package:directbite/app/services/app_state_service.dart';
import 'package:directbite/app/services/cart_service.dart';
import 'package:directbite/app/services/device_data.dart';
import 'package:directbite/app/services/order_service.dart';
import 'package:directbite/app/services/storage_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

Restaurant venue({int fee = 100, List<String> cuisines = const ['Burgers']}) =>
    Restaurant.fromJson({
      'id': 'r1',
      'name': 'Test Grill',
      'slug': 'test-grill',
      'cuisines': cuisines,
      'deliveryFee': fee,
      'opensAt': 'Opens 6:30 AM',
      'status': 'closed',
    });

MenuItemModel dish({
  int price = 500,
  String stock = 'in',
  int? left,
  int cheese = 50,
  bool hasCheese = true,
}) => MenuItemModel.fromJson({
  'id': 'd1',
  'categoryId': 'c1',
  'name': 'Burger',
  'price': price,
  'stock': stock,
  'stockLeft': left,
  'modifiers': [
    {
      'id': 'g1',
      'label': 'Extras',
      'options': [
        if (hasCheese) {'id': 'o1', 'label': 'Cheese', 'price': cheese},
      ],
    },
  ],
});

const line = CartLine(
  lineId: 'l1',
  itemId: 'd1',
  name: 'Burger',
  image: '',
  alt: '',
  basePrice: 500,
  modifiers: [
    CartModifier(
      id: 'o1',
      groupLabel: 'Extras',
      optionLabel: 'Cheese',
      price: 50,
    ),
  ],
  quantity: 3,
);

/// Test files run at the same time, so each needs its own storage folder.
final storageFolder = Directory.systemTemp
    .createTempSync('directbite_test')
    .path;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => storageFolder,
        );
    await GetStorage.init();
    await GetStorage().erase();
    Get.put(StorageService());
  });
  tearDown(() => Get.reset());

  test('opening time never repeats the word Opens', () {
    expect(venue().opensAt, '6:30 AM');
    expect(venue().statusLabel, 'Closed · opens 6:30 AM');
    expect(Restaurant.cleanOpensAt('11:00 AM'), '11:00 AM');
    expect(Restaurant.cleanOpensAt(' '), isNull);
  });

  test('cuisines without a category are added once', () {
    const known = [
      FoodCategory(id: 'burgers', label: 'Burgers', emoji: '', count: 0),
    ];
    final result = DemoRepository.withMissingCuisines(known, [
      venue(cuisines: ['Burgers', 'Fast Food']),
      venue(cuisines: ['fast food', 'Drinks']),
    ]);
    expect(result.map((c) => c.label), ['Burgers', 'Fast Food', 'Drinks']);
  });

  test('cart takes live prices, fees and stock limits', () {
    final cart = Get.put(CartService())..addLine(venue(), line);
    expect(cart.subtotal, 1650);

    cart.syncWithMenu(venue(fee: 150), [
      dish(price: 600, cheese: 70, stock: 'low', left: 2),
    ]);
    expect(cart.lines.single.quantity, 2);
    expect(cart.subtotal, (600 + 70) * 2);
    expect(cart.deliveryFee, 150);
  });

  test('cart explains dishes that can no longer be ordered', () {
    expect(line.problemWith(dish()), isNull);
    expect(line.problemWith(dish(stock: 'out')), contains('sold out'));
    expect(line.problemWith(null), contains('no longer on the menu'));
    expect(line.problemWith(dish(hasCheese: false)), contains('option'));
  });

  test('signing out leaves nothing personal, also after a restart', () {
    final state = Get.put(AppStateService());
    final cart = Get.put(CartService())..addLine(venue(), line);
    Get.put(OrderService());
    state.addAddress(label: 'Home', line: 'Street 1', area: 'Gulberg');
    state.updateContact(name: 'Someone', phone: '03001234567');
    state.toggleFavorite('r1');

    clearPersonalDeviceData();
    expect(state.addresses, isEmpty);
    expect(cart.lines, isEmpty);

    final reopened = AppStateService()..onInit();
    final reopenedCart = CartService()..onInit();
    expect(reopened.addresses, isEmpty);
    expect(reopened.customerName.value, isEmpty);
    expect(reopened.customerPhone.value, isEmpty);
    expect(reopened.favorites, isEmpty);
    expect(reopenedCart.lines, isEmpty);
  });
}
