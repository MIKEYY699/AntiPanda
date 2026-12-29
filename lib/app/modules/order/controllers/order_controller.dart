import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/models/order.dart';
import '../../../routes/app_routes.dart';
import '../../orders/controllers/orders_controller.dart';
import '../../shell/controllers/shell_controller.dart';

class OrderController extends GetxController {
  /// Already keeps every order up to date, so this page asks for nothing.
  final OrdersController _orders = Get.find<OrdersController>();
  final Rxn<OrderRecord> order = Rxn<OrderRecord>();
  final RxString status = 'placed'.obs;
  final RxBool cancelling = false.obs;
  Worker? _updates;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is OrderRecord) {
      order.value = args;
      status.value = args.status;
      _updates = ever(_orders.remoteOrders, (_) => _readStatus());
      _readStatus();
    }
  }

  @override
  void onClose() {
    _updates?.dispose();
    super.onClose();
  }

  void _readStatus() {
    final orderId = order.value?.serverOrderId;
    if (orderId == null || orderId.isEmpty) return;
    for (final item in _orders.remoteOrders) {
      if (item.serverOrderId == orderId) status.value = item.status;
    }
  }

  bool get trackingAvailable {
    try {
      Supabase.instance.client;
      return order.value?.serverOrderId?.isNotEmpty == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> cancelOrder() async {
    final currentOrder = order.value;
    if (currentOrder == null || cancelling.value) return;
    cancelling.value = true;
    try {
      final cancelled = await _orders.cancelOrder(
        currentOrder.copyWith(status: status.value),
      );
      if (cancelled) status.value = 'cancelled';
    } finally {
      cancelling.value = false;
    }
  }

  void goHome() {
    Get.until((route) => route.isFirst);
    Get.find<ShellController>().changeTab(ShellController.homeTab);
  }

  void browseRestaurants() {
    Get.until((route) => route.isFirst);
    Get.find<ShellController>().changeTab(ShellController.browseTab);
  }

  void orderAgain() {
    final slug = order.value?.restaurantSlug;
    Get.until((route) => route.isFirst);
    if (slug != null && slug.isNotEmpty) {
      Get.toNamed(AppRoutes.menuOf(slug));
    }
  }
}
