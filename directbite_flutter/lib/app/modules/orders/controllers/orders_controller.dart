import 'package:get/get.dart';

import '../../../services/order_service.dart';
import '../../../data/models/order.dart';

class OrdersController extends GetxController {
  final OrderService _orders = Get.find<OrderService>();

  List<OrderRecord> get orders => _orders.orders;

  void clearAll() {
    _orders.clear();
  }
}
