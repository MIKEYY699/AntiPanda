import 'package:get/get.dart';

import '../data/repositories/demo_repository.dart';
import '../services/app_state_service.dart';
import '../services/auth_service.dart';
import '../services/cart_service.dart';
import '../services/notification_service.dart';
import '../services/order_service.dart';
import '../services/storage_service.dart';

/// Services live for the whole app; screen controllers are bound per route.
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(StorageService(), permanent: true);
    Get.put(DemoRepository(), permanent: true);
    Get.put(AppStateService(), permanent: true);
    Get.put(CartService(), permanent: true);
    Get.put(OrderService(), permanent: true);
    Get.put(NotificationService(), permanent: true);
    Get.put(AuthService(), permanent: true);
  }
}
