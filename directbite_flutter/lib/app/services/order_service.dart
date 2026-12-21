import 'package:get/get.dart';

import '../core/utils/extensions.dart';
import '../data/models/order.dart';
import 'storage_service.dart';

class OrderService extends GetxService {
  static const _ordersKey = 'directbite.orders.flutter.v1';
  static const _ratingOverridesKey = 'directbite.restaurant_rating_overrides.v1';

  final StorageService _storage = Get.find<StorageService>();
  Timer? _statusTimer;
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
          (key, value) => MapEntry(
            key,
            Map<String, dynamic>.from(value as Map),
          ),
        ),
      );
    }
  }

  OrderRecord? get latest => orders.firstOrNull;

  int get pendingReviewCount => orders.where((o) => o.needsReviewPrompt).length;
  bool get hasPendingReview => pendingReviewCount > 0;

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

  void submitReview(
    OrderRecord order, {
    required int rating,
    String? comment,
  }) {
    final index = orders.indexWhere((o) => o.reference == order.reference);
    if (index < 0) return;
    final updated = orders[index].copyWith(
      status: 'delivered',
      rating: rating.clamp(1, 5),
      reviewComment: (comment ?? '').trim().isEmpty ? null : comment!.trim(),
      reviewDismissed: false,
    );
    orders[index] = updated;
    _applyRatingOverride(updated.restaurantSlug, updated.rating!);
    _persist();
  }

  void dismissReviewPrompt(OrderRecord order) {
    final index = orders.indexWhere((o) => o.reference == order.reference);
    if (index < 0) return;
    orders[index] = orders[index].copyWith(reviewDismissed: true);
    _persist();
  }

  double? effectiveRating(String slug, double baseRating) {
    final override = ratingOverrides[slug];
    if (override == null) return null;
    final count = (override['count'] as num?)?.toInt() ?? 0;
    final total = (override['total'] as num?)?.toDouble() ?? 0;
    if (count <= 0) return null;
    // Blend base rating with local user reviews (base weighted as 10 reviews).
    final blended = ((baseRating * 10) + total) / (10 + count);
    return double.parse(blended.toStringAsFixed(1));
  }

  void _applyRatingOverride(String slug, int rating) {
    final current = ratingOverrides[slug] ?? {'count': 0, 'total': 0};
    final count = ((current['count'] as num?)?.toInt() ?? 0) + 1;
    final total = ((current['total'] as num?)?.toDouble() ?? 0) + rating;
    ratingOverrides[slug] = {'count': count, 'total': total};
    _storage.writeObject(_ratingOverridesKey, Map<String, dynamic>.from(ratingOverrides));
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
