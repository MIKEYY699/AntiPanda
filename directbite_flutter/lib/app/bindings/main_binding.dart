import 'package:get/get.dart';

import '../modules/cart/controllers/checkout_controller.dart';
import '../modules/home/controllers/home_controller.dart';
import '../modules/orders/controllers/orders_controller.dart';
import '../modules/shell/controllers/shell_controller.dart';

class MainBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(ShellController());
    Get.put(HomeController());
    Get.put(CheckoutController());
    Get.put(OrdersController());
  }
}
