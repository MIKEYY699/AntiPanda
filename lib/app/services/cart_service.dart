import 'package:get/get.dart';

import '../data/models/cart_models.dart';
import '../data/models/menu_models.dart';
import '../data/models/restaurant.dart';
import 'storage_service.dart';

enum CartAddOutcome { added, merged, conflict, limitReached }

class CartService extends GetxService {
  static const _cartKey = 'directbite.cart.flutter.v1';

  /// The most of one dish, with the same options, in a single order.
  static const maxPerLine = 10;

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

  /// The highest quantity [line] may have: ten, or fewer when stock is low.
  /// Stock is shared by every line of the same dish, whatever its options.
  int maxQuantityFor(CartLine line) {
    final stock = line.stockLimit;
    if (stock == null) return maxPerLine;
    var others = 0;
    for (final other in lines) {
      if (other.itemId == line.itemId && other.lineId != line.lineId) {
        others += other.quantity;
      }
    }
    return (stock - others).clamp(0, maxPerLine).toInt();
  }

  CartAddOutcome addLine(Restaurant venue, CartLine line) {
    final snapshot = CartRestaurant.fromRestaurant(venue);
    final current = restaurant.value;
    if (current != null &&
        lines.isNotEmpty &&
        current.restaurantKey != snapshot.restaurantKey) {
      return CartAddOutcome.conflict;
    }
    final stampedLine = _stamp(line, snapshot);
    final index = lines.indexWhere(
      (existing) =>
          existing.signature == stampedLine.signature &&
          existing.restaurantKey == stampedLine.restaurantKey,
    );

    if (index >= 0) {
      final current = lines[index];
      // The new line carries the latest stock from the menu.
      final limit = maxQuantityFor(
        stampedLine.copyWith(lineId: current.lineId),
      );
      if (current.quantity >= limit) return CartAddOutcome.limitReached;
      final wanted = current.quantity + stampedLine.quantity;
      lines[index] = current.copyWith(
        quantity: wanted > limit ? limit : wanted,
      );
      restaurant.value ??= snapshot;
      _persist();
      return CartAddOutcome.merged;
    }

    final limit = maxQuantityFor(stampedLine);
    if (limit <= 0) return CartAddOutcome.limitReached;
    restaurant.value ??= snapshot;
    lines.add(
      stampedLine.quantity > limit
          ? stampedLine.copyWith(quantity: limit)
          : stampedLine,
    );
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
        .where((line) => line.restaurantKey == venue.restaurantKey)
        .toList(growable: false);
  }

  bool get hasMultipleRestaurants {
    final keys = lines.map((line) => line.restaurantKey).toSet();
    return keys.length > 1;
  }

  CartLine _stamp(CartLine line, CartRestaurant venue) {
    return CartLine(
      lineId: line.lineId,
      itemId: line.itemId,
      name: line.name,
      image: line.image,
      alt: line.alt,
      basePrice: line.basePrice,
      modifiers: line.modifiers,
      quantity: line.quantity,
      instructions: line.instructions,
      restaurantId: venue.id,
      restaurantSlug: venue.slug,
      restaurantName: venue.name,
      deliveryFee: venue.deliveryFee,
      minOrder: venue.minOrder,
      etaMin: venue.etaMin,
      etaMax: venue.etaMax,
      zones: venue.zones,
      stockLimit: line.stockLimit,
    );
  }

  /// Brings saved prices, fees and stock limits up to date with the live menu.
  /// Dishes that were removed stay in the cart so checkout can explain why.
  void syncWithMenu(Restaurant venue, List<MenuItemModel> items) {
    if (lines.isEmpty || restaurant.value?.id != venue.id) return;
    final byId = {for (final item in items) item.id: item};
    restaurant.value = CartRestaurant.fromRestaurant(venue);
    lines.assignAll(
      lines.map((line) {
        final item = byId[line.itemId];
        return item == null ? line : line.updatedFrom(item, venue);
      }).toList(),
    );
    _persist();
  }

  void updateQuantity(String lineId, int quantity) {
    final index = lines.indexWhere((line) => line.lineId == lineId);
    if (index < 0) return;
    if (quantity <= 0) {
      lines.removeAt(index);
      if (lines.isEmpty) restaurant.value = null;
    } else {
      final line = lines[index];
      final limit = maxQuantityFor(line);
      // Lowering is always allowed, even while still above the limit.
      if (quantity > line.quantity && quantity > limit) return;
      lines[index] = line.copyWith(quantity: quantity);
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
