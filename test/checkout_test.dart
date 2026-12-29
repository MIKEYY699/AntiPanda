import 'dart:io';

import 'package:directbite/app/data/models/cart_models.dart';
import 'package:directbite/app/data/models/menu_content.dart';
import 'package:directbite/app/data/models/menu_models.dart';
import 'package:directbite/app/data/models/payment.dart';
import 'package:directbite/app/data/models/restaurant.dart';
import 'package:directbite/app/data/repositories/demo_repository.dart';
import 'package:directbite/app/modules/cart/controllers/checkout_controller.dart';
import 'package:directbite/app/routes/app_routes.dart';
import 'package:directbite/app/services/app_state_service.dart';
import 'package:directbite/app/services/cart_service.dart';
import 'package:directbite/app/services/order_service.dart';
import 'package:directbite/app/services/storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

/// A menu whose dish changes when it is loaded again. Never uses the network.
class _FakeRepository extends DemoRepository {
  int price = 1000;
  int priceAfterLoad = 1000;
  String stockAfterLoad = 'in';
  String stock = 'in';

  @override
  Future<void> load({bool force = false}) async {
    if (force) {
      price = priceAfterLoad;
      stock = stockAfterLoad;
    }
    restaurants.assignAll([
      Restaurant.fromJson({
        'id': 'r1',
        'name': 'Test Grill',
        'slug': 'test-grill',
        'zones': ['Gulberg'],
        'deliveryFee': 100,
      }),
    ]);
    paymentMethods.assignAll([
      PaymentMethod.fromJson({'id': 'cod'}),
    ]);
    ready.value = true;
    revision.value++;
  }

  @override
  RestaurantMenu menuFor(String restaurantId) => RestaurantMenu(
    categories: const [],
    items: [
      MenuItemModel.fromJson({
        'id': 'd1',
        'categoryId': 'c1',
        'name': 'Burger',
        'price': price,
        'stock': stock,
      }),
    ],
    offers: const [],
    searchHint: '',
  );
}

/// Test files run at the same time, so each needs its own storage folder.
final storageFolder = Directory.systemTemp
    .createTempSync('directbite_test')
    .path;

void main() {
  late _FakeRepository repo;
  late CheckoutController checkout;

  Future<void> open(WidgetTester tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => storageFolder,
        );
    await tester.runAsync(() async {
      await GetStorage.init();
      await GetStorage().erase();
    });
    await tester.pumpWidget(
      GetMaterialApp(
        home: const Scaffold(body: Text('cart')),
        getPages: [
          GetPage(
            name: AppRoutes.orderSuccess,
            page: () => const Scaffold(body: Text('receipt')),
          ),
        ],
      ),
    );
    Get.put(StorageService());
    repo = _FakeRepository();
    Get.put<DemoRepository>(repo);
    final state = Get.put(AppStateService());
    Get.put(OrderService());
    Get.put(CartService()).addLine(
      repo.restaurants.first,
      const CartLine(
        lineId: 'l1',
        itemId: 'd1',
        name: 'Burger',
        image: '',
        alt: '',
        basePrice: 1000,
        modifiers: [],
        quantity: 1,
      ),
    );
    state.addAddress(label: 'Home', line: 'Street 1', area: 'Gulberg');
    state.updateContact(name: 'Someone', phone: '03001234567');
    checkout = Get.put(CheckoutController());
    await tester.pump();
    expect(checkout.blockerMessage, isNull);
  }

  Future<void> place(WidgetTester tester) async {
    await checkout.placeOrder();
    await tester.pumpAndSettle(const Duration(seconds: 1));
  }

  tearDown(() => Get.reset());

  testWidgets('places the order when nothing changed', (tester) async {
    await open(tester);
    await place(tester);
    expect(find.text('receipt'), findsOneWidget);
    expect(Get.find<OrderService>().orders.single.total, 1000 + 100 + 160 + 35);
    expect(Get.find<CartService>().isEmpty, isTrue);
  });

  testWidgets('a new price must be seen before ordering', (tester) async {
    await open(tester);
    repo.priceAfterLoad = 1200;
    await place(tester);
    expect(Get.find<OrderService>().orders, isEmpty);
    expect(checkout.subtotal, 1200);
    expect(checkout.placing.value, isFalse);

    await place(tester);
    expect(Get.find<OrderService>().orders.single.subtotal, 1200);
  });

  testWidgets('a dish that sold out is not ordered', (tester) async {
    await open(tester);
    repo.stockAfterLoad = 'out';
    await place(tester);
    expect(Get.find<OrderService>().orders, isEmpty);
    expect(checkout.blockerMessage, contains('sold out'));
  });
}
