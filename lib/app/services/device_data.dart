import 'package:get/get.dart';

import '../modules/cart/controllers/checkout_controller.dart';
import '../modules/orders/controllers/orders_controller.dart';
import 'app_state_service.dart';
import 'cart_service.dart';
import 'order_service.dart';

/// Removes everything personal kept on this phone (addresses, contact details,
/// favourites, cart and orders) so the next person to use it cannot see it.
void clearPersonalDeviceData() {
  if (Get.isRegistered<CheckoutController>()) {
    Get.find<CheckoutController>().removeCoupon();
  }
  if (Get.isRegistered<OrdersController>()) {
    Get.find<OrdersController>().remoteOrders.clear();
  }
  if (Get.isRegistered<AppStateService>()) {
    Get.find<AppStateService>().clearAccountData();
  }
  if (Get.isRegistered<CartService>()) {
    Get.find<CartService>().clear();
  }
  if (Get.isRegistered<OrderService>()) {
    Get.find<OrderService>().clear();
  }
}
