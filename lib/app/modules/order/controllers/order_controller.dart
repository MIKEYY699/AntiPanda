import 'dart:async';

import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/app_feedback.dart';
import '../../../data/models/order.dart';
import '../../../routes/app_routes.dart';
import '../../../services/order_service.dart';
import '../../shell/controllers/shell_controller.dart';

class OrderController extends GetxController {
  final OrderService _orders = Get.find<OrderService>();
  final Rxn<OrderRecord> order = Rxn<OrderRecord>();
  final RxString status = 'placed'.obs;
  final RxBool cancelling = false.obs;
  Timer? _pollTimer;
  RealtimeChannel? _statusChannel;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is OrderRecord) {
      order.value = args;
      status.value = args.status;
      _startStatusUpdates(args);
    }
  }

  @override
  void onClose() {
    _pollTimer?.cancel();
    final channel = _statusChannel;
    if (channel != null) {
      try {
        Supabase.instance.client.removeChannel(channel);
      } catch (_) {}
    }
    super.onClose();
  }

  bool get trackingAvailable {
    try {
      Supabase.instance.client;
      return order.value?.serverOrderId?.isNotEmpty == true;
    } catch (_) {
      return false;
    }
  }

  void _startStatusUpdates(OrderRecord order) {
    final orderId = order.serverOrderId;
    if (orderId == null || orderId.isEmpty) return;

    try {
      final client = Supabase.instance.client;
      _refreshStatus(orderId);
      _statusChannel = client
          .channel('flutter-order-$orderId')
          .onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: 'orders',
            callback: (payload) {
              final record = payload.newRecord;
              if (record['id']?.toString() == orderId) {
                final next = record['status'] as String?;
                if (next != null) status.value = next;
              }
            },
          )
          .subscribe();
      _pollTimer = Timer.periodic(
        const Duration(seconds: 10),
        (_) => _refreshStatus(orderId),
      );
    } catch (_) {}
  }

  Future<void> _refreshStatus(String orderId) async {
    try {
      final response = await Supabase.instance.client
          .from('orders')
          .select('status')
          .eq('id', orderId)
          .maybeSingle();
      final next = response?['status'] as String?;
      if (next != null) status.value = next;
    } catch (_) {}
  }

  Future<void> cancelOrder() async {
    final currentOrder = order.value;
    final orderId = currentOrder?.serverOrderId;
    if (status.value != 'placed' ||
        currentOrder == null ||
        orderId == null ||
        orderId.isEmpty) {
      AppFeedback.error('This order can no longer be cancelled.');
      return;
    }
    if (cancelling.value) return;

    cancelling.value = true;
    try {
      await _orders.cancelRemoteOrder(orderId);
      _orders.markCancelled(currentOrder);
      status.value = 'cancelled';
      AppFeedback.success('Order cancelled.');
    } catch (error) {
      await _refreshStatus(orderId);
      AppFeedback.error('Could not cancel the order: $error');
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
