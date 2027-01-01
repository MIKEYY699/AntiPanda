import 'package:latlong2/latlong.dart';

import 'dart:io';

import 'package:directbite/app/data/models/cart_models.dart';
import 'package:directbite/app/data/models/order.dart';
import 'package:directbite/app/data/models/restaurant.dart';
import 'package:directbite/app/data/repositories/demo_repository.dart';
import 'package:directbite/app/modules/menu/controllers/menu_controller.dart'
    as menu_page;
import 'package:directbite/app/modules/orders/controllers/orders_controller.dart';
import 'package:directbite/app/modules/orders/widgets/order_details_sheet.dart';
import 'package:directbite/app/modules/shell/controllers/shell_controller.dart';
import 'package:directbite/app/routes/app_routes.dart';
import 'package:directbite/app/services/app_state_service.dart';
import 'package:directbite/app/services/cart_service.dart';
import 'package:directbite/app/services/notification_service.dart';
import 'package:directbite/app/services/order_service.dart';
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

/// The Cart and Orders pages, used the way a customer uses them.
void main() {
  tearDown(() => Get.reset());

  Future<void> open(WidgetTester tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => storageFolder,
        );
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      // The real font: the stand-in used by tests is far wider.
      for (final family in ['PlusJakartaSans', 'FlutterTest']) {
        await (FontLoader(family)..addFont(
              rootBundle.load('assets/fonts/PlusJakartaSans-Variable.ttf'),
            ))
            .load();
      }
      await GetStorage.init();
      await GetStorage().erase();
      await tester.pumpWidget(const DirectBiteApp());
      final repo = Get.find<DemoRepository>();
      for (var i = 0; i < 50 && !repo.ready.value; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  }

  /// Fills the cart with enough of one dish to reach the minimum order.
  Restaurant fillCart() {
    final repo = Get.find<DemoRepository>();
    final venue = repo.restaurants.firstWhere((r) => r.isOpen);
    final dish = repo
        .menuFor(venue.id)
        .items
        .where((d) => !d.isOut && !d.isLow)
        .reduce((a, b) => a.effectivePrice > b.effectivePrice ? a : b);
    Get.find<CartService>().addLine(
      venue,
      CartLine(
        lineId: 'l1',
        itemId: dish.id,
        name: dish.name,
        image: '',
        alt: '',
        basePrice: dish.effectivePrice,
        modifiers: const [],
        quantity: 10,
      ),
    );
    return venue;
  }

  OrderRecord order(String status) => OrderRecord(
    reference: 'DB-$status',
    serverOrderId: 'id-$status',
    placedAt: DateTime(2026, 12, 12, 20, 45),
    restaurantName: 'Kitchen $status',
    restaurantSlug: 'kitchen',
    items: const [
      OrderItemRecord(name: 'Karahi', quantity: 1, total: 900, summary: ''),
    ],
    subtotal: 900,
    discount: 0,
    delivery: 100,
    tax: 144,
    serviceFee: 35,
    total: 1179,
    payment: 'Cash on delivery',
    addressLabel: 'Home',
    addressLine: 'House 12, Gulberg III',
    status: status,
  );

  testWidgets('notifications show in the open app and lead to the order', (
    tester,
  ) async {
    await open(tester);
    Get.find<OrdersController>().remoteOrders.add(order('accepted'));
    final service = Get.find<NotificationService>();
    Map<String, dynamic> row(String id, String title, String? orderId) => {
      'id': id,
      'title': title,
      'message': 'Details of $title',
      'is_read': false,
      'order_id': orderId,
      'created_at': '2026-12-29T12:00:00Z',
    };

    service.receive([row('1', 'Old', null)]);
    await settle(tester);
    expect(find.textContaining('Details of'), findsNothing);

    service.receive([row('2', 'News', null), ...service.items]);
    await settle(tester);
    await tester.tap(find.text('View'));
    await settle(tester);
    expect(find.text('Notifications'), findsWidgets);
    await tester.tap(find.text('News'));
    await settle(tester);
    expect(find.textContaining('not linked'), findsNothing);
    Get.key.currentState!.pop();
    await settle(tester);

    service.receive([row('3', 'Accepted', 'id-accepted'), ...service.items]);
    await settle(tester);
    expect(find.textContaining('Details of Accepted'), findsOneWidget);
    await tester.tap(find.text('View'));
    await settle(tester);
    expect(Get.currentRoute, AppRoutes.orders);
    expect(find.textContaining('Kitchen accepted'), findsWidgets);
    await settle(tester);
    expect(find.text('View'), findsNothing, reason: 'the message has left');
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('the cart button leads through what is missing', (tester) async {
    await open(tester);
    fillCart();
    Get.find<ShellController>().goToCart();
    await settle(tester);
    expect(find.text('Add delivery address'), findsOneWidget);

    Get.find<AppStateService>().addAddress(
      label: 'Home',
      line: 'House 12',
      area: 'Qila Didar Singh',
      place: const LatLng(32.135, 74.012),
      note: '',
    );
    await settle(tester);
    await tester.tap(find.text('Add contact details'));
    await settle(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Enter your name'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'Ali Khan');
    await tester.enterText(find.byType(TextField).at(1), '03001234567');
    await tester.tap(find.text('Save'));
    await settle(tester);

    expect(find.text('Ali Khan'), findsOneWidget);
    expect(find.textContaining('Place order · Rs'), findsOneWidget);
    await close(tester);
  });

  testWidgets('the bin at one removes the dish', (tester) async {
    await open(tester);
    fillCart();
    final cart = Get.find<CartService>();
    cart.updateQuantity(cart.lines.single.lineId, 1);
    Get.find<ShellController>().goToCart();
    await settle(tester);
    await tester.tap(find.byTooltip('Remove item'));
    await settle(tester);
    expect(cart.isEmpty, isTrue);
    expect(find.text('Hungry?'), findsOneWidget);
    expect(find.text('Browse').hitTestable(), findsWidgets);
    await close(tester);
  });

  testWidgets('orders are grouped and open their details', (tester) async {
    await open(tester);
    final saved = Get.find<OrderService>();
    for (final status in ['delivered', 'placed', 'cancelled']) {
      saved.save(order(status));
    }
    Get.find<ShellController>().changeTab(ShellController.ordersTab);
    await settle(tester);
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Kitchen placed'), lessThan(top('Past orders')));
    expect(top('Kitchen delivered'), greaterThan(top('Past orders')));
    expect(top('Kitchen cancelled'), greaterThan(top('Past orders')));

    await tester.tap(find.text('Kitchen placed'));
    await settle(tester);
    expect(find.text('Cancel order'), findsOneWidget);
    Get.back<void>();
    await settle(tester);
    await tester.tap(find.text('Kitchen delivered'));
    await settle(tester);
    expect(find.text('How was your order?'), findsOneWidget);
    expect(find.text('Cancel order'), findsNothing);
    await close(tester);
  });

  testWidgets('a notification opens its order once', (tester) async {
    await open(tester);
    Get.find<OrderService>().save(order('preparing'));
    final orders = Get.find<OrdersController>();
    expect(await orders.focusOrder('id-preparing'), isTrue);
    Get.toNamed(AppRoutes.orders);
    await settle(tester);
    expect(find.byType(OrderDetailsSheet), findsOneWidget);
    expect(orders.focusedOrderId.value, isNull);
    await close(tester);
  });

  testWidgets('adding a dish shows a message that blocks nothing', (
    tester,
  ) async {
    await open(tester);
    final repo = Get.find<DemoRepository>();
    final venue = repo.restaurants.firstWhere(
      (r) =>
          r.isOpen &&
          repo.menuFor(r.id).items.any((d) => !d.isOut && !d.hasModifiers),
    );
    final dish = repo
        .menuFor(venue.id)
        .items
        .firstWhere((d) => !d.isOut && !d.hasModifiers);
    Get.toNamed(AppRoutes.menuOf(venue.slug));
    await settle(tester);
    final menu = Get.find<menu_page.MenuController>();
    menu.openItem(Get.context!, dish);
    await settle(tester);
    expect(find.text('${dish.name} added to cart'), findsOneWidget);
    expect(Get.isDialogOpen, isNot(isTrue));

    // Going back works at once, while the message is still there.
    menu.goBack();
    await settle(tester);
    expect(Get.currentRoute, AppRoutes.home);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await close(tester);
  });
}
