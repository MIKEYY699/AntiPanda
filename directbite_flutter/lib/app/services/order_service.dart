import 'package:get/get.dart';

import '../core/utils/extensions.dart';
import '../data/models/order.dart';
import 'storage_service.dart';

class OrderService extends GetxService {
  static const _ordersKey = 'directbite.orders.flutter.v1';

  final StorageService _storage = Get.find<StorageService>();
  final RxList<OrderRecord> orders = <OrderRecord>[].obs;

  @override
  void onInit() {
    super.onInit();
    orders.assignAll(
      _storage
          .readObjectList(_ordersKey)
          .map(OrderRecord.fromJson)
          .toList(growable: false),
    );
  }

  OrderRecord? get latest => orders.firstOrNull;

  void save(OrderRecord order) {
    orders.insert(0, order);
    if (orders.length > 20) {
      orders.removeRange(20, orders.length);
    }
    _storage.writeObjectList(
      _ordersKey,
      orders.map((item) => item.toJson()).toList(),
    );
  }

  void clear() {
    orders.clear();
    _storage.writeObjectList(_ordersKey, const []);
  }
}
