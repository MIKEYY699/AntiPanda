import 'package:get/get.dart';

import '../../../services/order_service.dart';
import '../../../data/models/order.dart';

class OrdersController extends GetxController {
  final OrderService _orders = Get.find<OrderService>();

  List<OrderRecord> get orders => _orders.orders;
  bool get hasPendingReview => _orders.hasPendingReview;

  void clearAll() {
    _orders.clear();
  }

  void submitReview(OrderRecord order, {required int rating, String? comment}) {
    _orders.submitReview(order, rating: rating, comment: comment);
  }

  void dismissReview(OrderRecord order) {
    _orders.dismissReviewPrompt(order);
  }
}
