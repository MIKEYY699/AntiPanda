import 'package:get/get.dart';

import '../data/models/cart_models.dart';
import '../data/models/restaurant.dart';
import 'storage_service.dart';

enum CartAddOutcome { added, merged, conflict }

class CartService extends GetxService {
  static const _cartKey = 'directbite.cart.flutter.v1';

  final StorageService _storage = Get.find<StorageService>();

  final Rx<CartRestaurant?> restaurant = Rx<CartRestaurant?>(null);
  final RxList<CartLine> lines = <CartLine>[].obs;

  @override
  void onInit() {
    super.onInit();
    _hydrate();
  }

  bool get isEmpty => lines.isEmpty;
  bool get isNotEmpty => lines.isNotEmpty;

  int get itemCount => lines.fold(0, (sum, line) => sum + line.quantity);
  int get lineCount => lines.length;
  int get subtotal => lines.fold(0, (sum, line) => sum + line.total);
  int get deliveryFee => restaurant.value?.deliveryFee ?? 0;
  int get minOrder => restaurant.value?.minOrder ?? 0;

  int get quantityForRestaurant {
    final current = restaurant.value;
    if (current == null) return 0;
    return itemCount;
  }

  int quantityForItem(String itemId) {
    var total = 0;
    for (final line in lines) {
      if (line.itemId == itemId) total += line.quantity;
    }
    return total;
  }

  CartAddOutcome addLine(Restaurant venue, CartLine line) {
    final index = lines.indexWhere(
      (existing) => existing.signature == line.signature,
    );

    if (index >= 0) {
      final merged = lines[index].copyWith(
        quantity: lines[index].quantity + line.quantity,
      );
      lines[index] = merged;
      restaurant.value ??= CartRestaurant.fromRestaurant(venue);
      _persist();
      return CartAddOutcome.merged;
    }

    restaurant.value ??= CartRestaurant.fromRestaurant(venue);
    lines.add(line);
    _persist();
    return CartAddOutcome.added;
  }

  void startNewCart(Restaurant venue, CartLine line) {
    final snapshot = CartRestaurant.fromRestaurant(venue);
    lines.clear();
    restaurant.value = snapshot;
    lines.add(_stamp(line, snapshot));
    _persist();
  }

  List<CartLine> linesFor(CartRestaurant venue) {
    return lines
        .where(
          (line) =>
              line.restaurantKey ==
              (venue.slug.isNotEmpty ? 'slug:${venue.slug}' : 'id:${venue.id}'),
        )
        .toList(growable: false);
  }

  bool get hasMultipleRestaurants {
    final keys = lines.map((line) => line.restaurantKey).toSet();
    return keys.length > 1;
  }

  void updateQuantity(String lineId, int quantity) {
    final index = lines.indexWhere((line) => line.lineId == lineId);
    if (index < 0) return;
    if (quantity <= 0) {
      lines.removeAt(index);
      if (lines.isEmpty) restaurant.value = null;
    } else {
      lines[index] = lines[index].copyWith(quantity: quantity);
    }
    _persist();
  }

  void updateInstructions(String lineId, String instructions) {
    final index = lines.indexWhere((line) => line.lineId == lineId);
    if (index < 0) return;
    lines[index] = lines[index].copyWith(instructions: instructions.trim());
    _persist();
  }

  void removeLine(String lineId) {
    lines.removeWhere((line) => line.lineId == lineId);
    if (lines.isEmpty) restaurant.value = null;
    _persist();
  }

  void clear() {
    lines.clear();
    restaurant.value = null;
    _storage.remove(_cartKey);
  }

  void _hydrate() {
    final raw = _storage.readObject(_cartKey);
    if (raw == null) return;

    final venue = raw['restaurant'];
    if (venue is Map) {
      restaurant.value = CartRestaurant.fromJson(
        Map<String, dynamic>.from(venue),
      );
    }

    final storedLines = raw['lines'];
    if (storedLines is List) {
      lines.assignAll(
        storedLines.whereType<Map>().map(
          (line) => CartLine.fromJson(Map<String, dynamic>.from(line)),
        ),
      );
    }

    if (lines.isEmpty) {
      restaurant.value = null;
    }
  }

  void _persist() {
    if (lines.isEmpty) {
      _storage.remove(_cartKey);
      return;
    }
    _storage.writeObject(_cartKey, {
      'restaurant': restaurant.value?.toJson(),
      'lines': lines.map((line) => line.toJson()).toList(),
    });
  }
}
