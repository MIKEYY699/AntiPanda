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

  /// The order a notification asked for, until the Orders page opens it.
  final RxnString focusedOrderId = RxnString();

  /// Live updates do the work. This only catches one that got lost, and only
  /// runs while there is an order to wait for.
  static const _backupCheck = Duration(minutes: 1);
  Timer? _backupTimer;
  RealtimeChannel? _ordersChannel;
  StreamSubscription<AuthState>? _authSubscription;
  final List<Worker> _workers = [];
  String? _userId;
  bool _refreshAgain = false;

  /// Ratings this customer has given, by order ID. Null until they are loaded.
  Map<String, int>? _ratings;

  @override
  void onInit() {
    super.onInit();
    _workers
      ..add(ever(remoteOrders, (_) => _updateBackupCheck()))
      ..add(
        ever(_orders.orders, (_) {
          _updateBackupCheck();
          // An order was just placed on this phone.
          final known = remoteOrders.map((order) => order.reference).toSet();
          if (_orders.orders.any(
            (order) => needsWatching(order) && !known.contains(order.reference),
          )) {
            refreshRemote();
          }
        }),
      );
    try {
      final auth = Supabase.instance.client.auth;
      _authSubscription = auth.onAuthStateChange.listen(
        (state) => _useAccount(state.session?.user.id),
        onError: (_) {},
      );
      _useAccount(auth.currentUser?.id);
    } catch (_) {
      // Supabase is not configured.
    }
  }

  @override
  void onClose() {
    for (final worker in _workers) {
      worker.dispose();
    }
    _authSubscription?.cancel();
    _backupTimer?.cancel();
    _unsubscribe();
    super.onClose();
  }

  /// Runs once per customer; a renewed login keeps the same one.
  void _useAccount(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _ratings = null;
    _unsubscribe();
    remoteOrders.clear();
    if (userId == null) return;
    _subscribe();
    refreshRemote();
  }

  bool get hasOrderOnTheWay => orders.any(needsWatching);

  /// An order that can still change. One that nobody finished stops counting
  /// after a day, so the app does not keep asking about it forever.
  static bool needsWatching(OrderRecord order, {DateTime? now}) =>
      order.isActive &&
      (order.serverOrderId ?? '').isNotEmpty &&
      (now ?? DateTime.now()).difference(order.placedAt) <
          const Duration(days: 1);

  void _updateBackupCheck() {
    if (_userId == null || !orders.any(needsWatching)) {
      _backupTimer?.cancel();
      _backupTimer = null;
      return;
    }
    _backupTimer ??= Timer.periodic(_backupCheck, (_) {
      _updateBackupCheck();
      if (_backupTimer != null) refreshRemote();
    });
  }

  List<OrderRecord> get orders {
    final byReference = <String, OrderRecord>{};
    for (final order in _orders.orders) {
      byReference[order.reference] = order;
    }
    for (final order in remoteOrders) {
      byReference[order.reference] = order;
    }
    return byReference.values.toList()
      ..sort((a, b) => b.placedAt.compareTo(a.placedAt));
  }

  bool get hasPendingReview => _orders.hasPendingReview;

  Future<bool> focusOrder(String orderId) async {
    for (final order in orders) {
      if (order.serverOrderId == orderId) {
        focusedOrderId.value = orderId;
        return true;
      }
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
      focusedOrderId.value = orderId;
      return true;
    } catch (error) {
      this.error.value = error.toString();
      return false;
    }
  }

  /// Loads this customer's orders. [ratings] also loads their ratings again;
  /// those only change when the customer gives one.
  Future<void> refreshRemote({bool ratings = false}) async {
    if (ratings) _ratings = null;
    if (loading.value) {
      _refreshAgain = true;
      return;
    }
    loading.value = true;
    error.value = null;
    try {
      do {
        _refreshAgain = false;
        await _loadOrders();
      } while (_refreshAgain);
    } catch (error) {
      this.error.value = error.toString();
    } finally {
      loading.value = false;
    }
  }

  Future<void> _loadOrders() async {
    final client = Supabase.instance.client;
    final userId = client.auth.currentUser?.id;
    if (userId == null) {
      remoteOrders.clear();
      return;
    }

    final rows = await client
        .from('orders')
        .select(_orderSelect)
        .order('placed_at', ascending: false)
        .limit(50);

    var ratings = _ratings;
    if (ratings == null) {
      try {
        final reviews = await client
            .from('order_reviews')
            .select('order_id, rating');
        ratings = {
          for (final review in reviews)
            review['order_id'].toString(): (review['rating'] as num).toInt(),
        };
        if (userId == client.auth.currentUser?.id) _ratings = ratings;
      } catch (_) {
        // The next refresh tries again.
      }
    }

    // Someone else signed in while this was loading.
    if (userId != client.auth.currentUser?.id) return;

    final repository = Get.find<DemoRepository>();
    remoteOrders.assignAll(
      rows.map(
        (row) => _orderFromData(row, repository, ratings: ratings ?? const {}),
      ),
    );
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
    var connectedBefore = false;
    try {
      _ordersChannel = Supabase.instance.client
          .channel('flutter-my-orders')
          .onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: 'orders',
            callback: (_) => refreshRemote(),
          )
          .subscribe((status, _) {
            if (status != RealtimeSubscribeStatus.subscribed) return;
            // Back after a pause, for example in the background: catch up.
            if (connectedBefore) refreshRemote();
            connectedBefore = true;
          });
    } catch (_) {}
  }

  void _unsubscribe() {
    final channel = _ordersChannel;
    _ordersChannel = null;
    if (channel == null) return;
    try {
      Supabase.instance.client.removeChannel(channel);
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
    if (saved) await refreshRemote(ratings: true);
    return saved;
  }

  void dismissReview(OrderRecord order) {
    _orders.dismissReviewPrompt(order);
  }
}
