import 'dart:async';

import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/app_feedback.dart';
import '../../../services/order_service.dart';
import '../../../data/models/order.dart';
import '../../../data/repositories/demo_repository.dart';

class OrdersController extends GetxController {
  static const _orderSelect =
      'id, reference, restaurant_id, status, subtotal, discount, delivery_fee, tax, service_fee, total, payment_method, delivery_address, coupon_code, placed_at, order_items(*)';

  final OrderService _orders = Get.find<OrderService>();
  final RxList<OrderRecord> remoteOrders = <OrderRecord>[].obs;
  final RxBool loading = false.obs;
  final RxnString error = RxnString();
  final RxnString cancellingOrderId = RxnString();
  final RxnString focusedOrderId = RxnString();
  Timer? _pollTimer;
  RealtimeChannel? _ordersChannel;
  StreamSubscription<dynamic>? _authSubscription;

  @override
  void onInit() {
    super.onInit();
    refreshRemote();
    _subscribe();
    try {
      _authSubscription = Supabase.instance.client.auth.onAuthStateChange
          .listen((_) {
            if (Supabase.instance.client.auth.currentSession != null &&
                _ordersChannel == null &&
                _pollTimer == null) {
              _subscribe();
            }
          });
    } catch (_) {}
  }

  @override
  void onClose() {
    _pollTimer?.cancel();
    _authSubscription?.cancel();
    final channel = _ordersChannel;
    if (channel != null) {
      try {
        Supabase.instance.client.removeChannel(channel);
      } catch (_) {}
    }
    super.onClose();
  }

  List<OrderRecord> get orders {
    final byReference = <String, OrderRecord>{};
    for (final order in _orders.orders) {
      byReference[order.reference] = order;
    }
    for (final order in remoteOrders) {
      byReference[order.reference] = order;
    }
    final combined = byReference.values.toList();
    final focusedId = focusedOrderId.value;
    combined.sort((a, b) {
      final aFocused = a.serverOrderId == focusedId;
      final bFocused = b.serverOrderId == focusedId;
      if (aFocused != bFocused) return aFocused ? -1 : 1;
      return b.placedAt.compareTo(a.placedAt);
    });
    return combined;
  }

  bool get hasPendingReview => _orders.hasPendingReview;

  Future<bool> focusOrder(String orderId) async {
    focusedOrderId.value = orderId;
    for (final order in orders) {
      if (order.serverOrderId == orderId) return true;
    }

    try {
      final row = await Supabase.instance.client
          .from('orders')
          .select(_orderSelect)
          .eq('id', orderId)
          .maybeSingle();
      if (row == null) return false;

      final order = _orderFromData(
        Map<String, dynamic>.from(row),
        Get.find<DemoRepository>(),
      );
      final existingIndex = remoteOrders.indexWhere(
        (item) => item.reference == order.reference,
      );
      if (existingIndex >= 0) {
        remoteOrders[existingIndex] = order;
      } else {
        remoteOrders.add(order);
      }
      remoteOrders.sort((a, b) => b.placedAt.compareTo(a.placedAt));
      return true;
    } catch (error) {
      this.error.value = error.toString();
      return false;
    }
  }

  Future<void> refreshRemote() async {
    if (loading.value) return;
    loading.value = true;
    error.value = null;
    try {
      final client = Supabase.instance.client;
      final session = client.auth.currentSession;
      if (session == null) {
        remoteOrders.clear();
        return;
      }
      if (_ordersChannel == null && _pollTimer == null) {
        _subscribe();
      }

      final rows = await client
          .from('orders')
          .select(_orderSelect)
          .order('placed_at', ascending: false)
          .limit(50);

      // Ratings this customer has already given
      final ratings = <String, int>{};
      try {
        final reviews = await client
            .from('order_reviews')
            .select('order_id, rating');
        for (final review in reviews) {
          ratings[review['order_id'].toString()] = (review['rating'] as num)
              .toInt();
        }
      } catch (_) {}

      final repository = Get.find<DemoRepository>();
      remoteOrders.assignAll(
        (rows as List<dynamic>).map(
          (row) => _orderFromData(
            Map<String, dynamic>.from(row as Map),
            repository,
            ratings: ratings,
          ),
        ),
      );
    } catch (error) {
      this.error.value = error.toString();
    } finally {
      loading.value = false;
    }
  }

  OrderRecord _orderFromData(
    Map<String, dynamic> data,
    DemoRepository repository, {
    Map<String, int> ratings = const {},
  }) {
    final restaurant = repository.byId(data['restaurant_id'] as String?);
    final itemRows = (data['order_items'] as List? ?? const <dynamic>[])
        .cast<dynamic>();
    final items = itemRows
        .map((row) {
          final item = Map<String, dynamic>.from(row as Map);
          return OrderItemRecord(
            name: item['name'] as String? ?? '',
            quantity: (item['quantity'] as num?)?.toInt() ?? 1,
            total: (item['line_total'] as num?)?.toInt() ?? 0,
            summary: OrderItemRecord.optionsFrom(item['modifiers']),
          );
        })
        .toList(growable: false);

    final placedAt =
        DateTime.tryParse(data['placed_at'] as String? ?? '')?.toLocal() ??
        DateTime.now();
    final total = (data['total'] as num?)?.toInt() ?? 0;
    final delivery = (data['delivery_fee'] as num?)?.toInt() ?? 0;
    final subtotal = (data['subtotal'] as num?)?.toInt() ?? total;
    final deliveryAddress = data['delivery_address'] as String? ?? '';
    final order = OrderRecord(
      reference: data['reference'] as String? ?? '',
      serverOrderId: data['id']?.toString(),
      placedAt: placedAt,
      restaurantName: restaurant?.name ?? 'Restaurant',
      restaurantSlug: restaurant?.slug ?? '',
      items: items,
      subtotal: subtotal,
      discount: (data['discount'] as num?)?.toInt() ?? 0,
      delivery: delivery,
      tax: (data['tax'] as num?)?.toInt() ?? 0,
      serviceFee: (data['service_fee'] as num?)?.toInt() ?? 0,
      total: total,
      payment: data['payment_method'] as String? ?? '',
      addressLabel: deliveryAddress.isEmpty ? '' : 'Delivery address',
      addressLine: deliveryAddress,
      couponCode: data['coupon_code'] as String?,
      status: data['status'] as String? ?? 'placed',
    );
    return order.copyWith(rating: ratings[data['id']?.toString()]);
  }

  void _subscribe() {
    try {
      final client = Supabase.instance.client;
      if (client.auth.currentSession == null) return;
      _ordersChannel = client
          .channel('flutter-my-orders')
          .onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: 'orders',
            callback: (_) => refreshRemote(),
          )
          .subscribe();
      _pollTimer = Timer.periodic(
        const Duration(seconds: 15),
        (_) => refreshRemote(),
      );
    } catch (_) {}
  }

  void clearAll() {
    _orders.clear();
  }

  Future<bool> cancelOrder(OrderRecord order) async {
    final orderId = order.serverOrderId;
    if (order.status != 'placed' || orderId == null || orderId.isEmpty) {
      AppFeedback.error('This order can no longer be cancelled.');
      return false;
    }
    if (cancellingOrderId.value != null) return false;

    cancellingOrderId.value = orderId;
    try {
      await _orders.cancelRemoteOrder(orderId);
      _orders.markCancelled(order);
      final index = remoteOrders.indexWhere(
        (item) => item.reference == order.reference,
      );
      if (index >= 0) {
        remoteOrders[index] = remoteOrders[index].copyWith(status: 'cancelled');
      }
      AppFeedback.success('Order cancelled.');
      return true;
    } catch (error) {
      AppFeedback.error('Could not cancel the order: $error');
      await refreshRemote();
      return false;
    } finally {
      cancellingOrderId.value = null;
    }
  }

  Future<bool> submitReview(
    OrderRecord order, {
    required int rating,
    String? comment,
  }) async {
    final saved = await _orders.submitReview(
      order,
      rating: rating,
      comment: comment,
    );
    if (saved) await refreshRemote();
    return saved;
  }

  void dismissReview(OrderRecord order) {
    _orders.dismissReviewPrompt(order);
  }
}
