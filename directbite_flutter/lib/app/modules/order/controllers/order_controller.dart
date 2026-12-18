import 'package:get/get.dart';

import '../../../data/models/order.dart';
import '../../../routes/app_routes.dart';
import '../../shell/controllers/shell_controller.dart';

class OrderController extends GetxController {
  final Rxn<OrderRecord> order = Rxn<OrderRecord>();

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is OrderRecord) {
      order.value = args;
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
