import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/utils/extensions.dart';
import '../data/models/order.dart';
import 'storage_service.dart';

class OrderService extends GetxService {
  static const _ordersKey = 'directbite.orders.flutter.v1';
  static const _ratingOverridesKey =
      'directbite.restaurant_rating_overrides.v1';

  final StorageService _storage = Get.find<StorageService>();
  final RxList<OrderRecord> orders = <OrderRecord>[].obs;

  /// slug -> {count, total}
  final RxMap<String, Map<String, dynamic>> ratingOverrides =
      <String, Map<String, dynamic>>{}.obs;

  @override
  void onInit() {
    super.onInit();
    orders.assignAll(
      _storage
          .readObjectList(_ordersKey)
          .map(OrderRecord.fromJson)
          .toList(growable: false),
    );
    final raw = _storage.readObject(_ratingOverridesKey);
    if (raw != null) {
      ratingOverrides.assignAll(
        raw.map(
          (key, value) =>
              MapEntry(key, Map<String, dynamic>.from(value as Map)),
        ),
      );
    }
  }

  OrderRecord? get latest => orders.firstOrNull;

  int get pendingReviewCount => orders.where((o) => o.needsReviewPrompt).length;
  bool get hasPendingReview => pendingReviewCount > 0;

  bool get usesSupabase {
    try {
      Supabase.instance.client;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<({String reference, String orderId})> placeRemoteOrder({
    required String reference,
    required String restaurantId,
    required String customerName,
    required String customerPhone,
    required String paymentMethod,
    required String deliveryAddress,
    required LatLng place,
    required String? couponCode,
    required int subtotal,
    required int discount,
    required int deliveryFee,
    required int tax,
    required int serviceFee,
    required int total,
    required List<Map<String, dynamic>> items,
  }) async {
    final client = Supabase.instance.client;
    if (client.auth.currentSession == null) {
      await client.auth.signInAnonymously();
    }

    try {
      final response = await _placeInArea(client, place, {
        'p_restaurant_id': restaurantId,
        'p_reference': reference,
        'p_customer_name': customerName,
        'p_customer_phone': customerPhone,
        'p_payment_method': paymentMethod,
        'p_delivery_address': deliveryAddress,
        'p_coupon_code': couponCode ?? '',
        'p_subtotal': subtotal,
        'p_discount': discount,
        'p_delivery_fee': deliveryFee,
        'p_tax': tax,
        'p_service_fee': serviceFee,
        'p_total': total,
        'p_items': items,
      });

      final orderId = orderIdFrom(response);
      if (orderId == null) {
        final existing = await _findOrderId(client, reference);
        if (existing != null) {
          return (reference: reference, orderId: existing);
        }
        throw Exception('The server did not return an order ID.');
      }
      return (reference: reference, orderId: orderId);
    } on PostgrestException {
      final existing = await _findOrderId(client, reference);
      if (existing != null) {
        return (reference: reference, orderId: existing);
      }
      rethrow;
    } catch (error, stackTrace) {
      try {
        final existing = await _findOrderId(client, reference);
        if (existing != null) {
          return (reference: reference, orderId: existing);
        }
      } catch (lookupError) {
        throw OrderSubmissionUnconfirmedException(
          reference,
          cause: StateError('$error; order lookup failed: $lookupError'),
        );
      }
      Error.throwWithStackTrace(
        OrderSubmissionUnconfirmedException(reference, cause: error),
        stackTrace,
      );
    }
  }

  /// The database refuses an order whose place is outside the town.
  Future<dynamic> _placeInArea(
    SupabaseClient client,
    LatLng place,
    Map<String, dynamic> params,
  ) async {
    try {
      return await client.rpc(
        'place_order_in_area',
        params: {'p_lat': place.latitude, 'p_lng': place.longitude, ...params},
      );
    } on PostgrestException catch (error) {
      if (error.code != 'PGRST202') rethrow;
      // database/service_area.sql has not been run yet.
      return client.rpc('place_order', params: params);
    }
  }

  /// The order ID in the server's reply: a plain ID, a row, or a list of rows.
  static String? orderIdFrom(dynamic reply) {
    if (reply is List) return reply.isEmpty ? null : orderIdFrom(reply.first);
    if (reply is Map) return orderIdFrom(reply['id'] ?? reply['order_id']);
    final id = reply?.toString().trim() ?? '';
    return id.isEmpty ? null : id;
  }

  Future<String?> _findOrderId(SupabaseClient client, String reference) async {
    final order = await client
        .from('orders')
        .select('id')
        .eq('reference', reference)
        .maybeSingle();
    final id = order?['id'];
    return id?.toString();
  }

  void saveAll(List<OrderRecord> newOrders) {
    orders.insertAll(0, newOrders);
    if (orders.length > 20) {
      orders.removeRange(20, orders.length);
    }
    _persist();
  }

  void save(OrderRecord order) {
    orders.insert(0, order);
    if (orders.length > 20) {
      orders.removeRange(20, orders.length);
    }
    _persist();
  }

  void markCancelled(OrderRecord order) {
    final index = orders.indexWhere(
      (item) => item.reference == order.reference,
    );
    if (index < 0) return;
    orders[index] = orders[index].copyWith(status: 'cancelled');
    _persist();
  }

  Future<void> cancelRemoteOrder(String orderId) async {
    try {
      await Supabase.instance.client.rpc(
        'cancel_customer_order',
        params: {'p_order_id': orderId},
      );
    } on PostgrestException catch (error) {
      if (error.code == 'PGRST202' ||
          (error.code == '42703' && error.message.contains('customer_id'))) {
        throw StateError(
          'Order cancellation is not fully configured on the server yet. '
          'Run the latest customer_order_cancellation_migration.sql in the Supabase SQL Editor, then try again.',
        );
      }
      rethrow;
    }
  }

  /// Saves the rating in the database first, then remembers it on this phone.
  Future<bool> submitReview(
    OrderRecord order, {
    required int rating,
    String? comment,
  }) async {
    final orderId = order.serverOrderId;
    if (orderId == null || orderId.isEmpty) return false;
    final stars = rating.clamp(1, 5);
    final text = (comment ?? '').trim();
    try {
      await Supabase.instance.client.rpc(
        'submit_order_review',
        params: {
          'p_order_id': orderId,
          'p_rating': stars,
          'p_comment': text.isEmpty ? null : text,
        },
      );
    } catch (e) {
      debugPrint('Could not save rating: $e');
      return false;
    }
    final index = orders.indexWhere((o) => o.reference == order.reference);
    if (index >= 0) {
      orders[index] = orders[index].copyWith(
        status: 'delivered',
        rating: stars,
        reviewComment: text.isEmpty ? null : text,
        reviewDismissed: false,
      );
      _persist();
    }
    return true;
  }

  void dismissReviewPrompt(OrderRecord order) {
    final index = orders.indexWhere((o) => o.reference == order.reference);
    if (index < 0) return;
    orders[index] = orders[index].copyWith(reviewDismissed: true);
    _persist();
  }

  double? effectiveRating(String slug, double baseRating) {
    // Only the real rating from the database is shown.
    return null;
  }

  void _applyRatingOverride(String slug, int rating) {
    final current = ratingOverrides[slug] ?? {'count': 0, 'total': 0};
    final count = ((current['count'] as num?)?.toInt() ?? 0) + 1;
    final total = ((current['total'] as num?)?.toDouble() ?? 0) + rating;
    ratingOverrides[slug] = {'count': count, 'total': total};
    _storage.writeObject(
      _ratingOverridesKey,
      Map<String, dynamic>.from(ratingOverrides),
    );
  }

  void _persist() {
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

class OrderSubmissionUnconfirmedException implements Exception {
  const OrderSubmissionUnconfirmedException(this.reference, {this.cause});

  final String reference;
  final Object? cause;

  @override
  String toString() =>
      'Exception: Could not confirm whether your order was placed. Check My Orders '
      'before trying again. Reference: $reference'
      '${cause == null ? '' : ' ($cause)'}';
}
