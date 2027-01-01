import '../../core/utils/formatters.dart';
import 'menu_models.dart';
import 'restaurant.dart';

class CartRestaurant {
  const CartRestaurant({
    required this.id,
    required this.name,
    required this.slug,
    required this.etaMin,
    required this.etaMax,
    required this.deliveryFee,
    required this.minOrder,
    required this.zones,
    this.taxPercent = Restaurant.defaultTaxPercent,
  });

  final String id;
  final String name;
  final String slug;
  final int etaMin;
  final int etaMax;
  final int deliveryFee;
  final int minOrder;
  final List<String> zones;
  final int taxPercent;

  factory CartRestaurant.fromRestaurant(Restaurant restaurant) {
    return CartRestaurant(
      id: restaurant.id,
      name: restaurant.name,
      slug: restaurant.slug,
      etaMin: restaurant.etaMin,
      etaMax: restaurant.etaMax,
      deliveryFee: restaurant.deliveryFee,
      minOrder: restaurant.minOrder,
      zones: List<String>.from(restaurant.zones),
      taxPercent: restaurant.taxPercent,
    );
  }

  factory CartRestaurant.fromJson(Map<String, dynamic> json) {
    return CartRestaurant(
      id: json['id'] as String,
      name: json['name'] as String,
      slug: json['slug'] as String,
      etaMin: (json['etaMin'] as num?)?.toInt() ?? 0,
      etaMax: (json['etaMax'] as num?)?.toInt() ?? 0,
      deliveryFee: (json['deliveryFee'] as num?)?.toInt() ?? 0,
      minOrder: (json['minOrder'] as num?)?.toInt() ?? 0,
      zones: (json['zones'] as List? ?? const [])
          .map((item) => item as String)
          .toList(growable: false),
      taxPercent:
          (json['taxPercent'] as num?)?.toInt() ?? Restaurant.defaultTaxPercent,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'slug': slug,
    'etaMin': etaMin,
    'etaMax': etaMax,
    'deliveryFee': deliveryFee,
    'minOrder': minOrder,
    'zones': zones,
    'taxPercent': taxPercent,
  };

  String get eta => etaMin == etaMax ? '$etaMin min' : '$etaMin–$etaMax min';
  bool get hasFreeDelivery => deliveryFee == 0;
  String get feeLabel => deliveryFeeLabel(deliveryFee);
  String get restaurantKey => slug.isNotEmpty ? 'slug:$slug' : 'id:$id';
}

class CartModifier {
  const CartModifier({
    this.id = '',
    required this.groupLabel,
    required this.optionLabel,
    required this.price,
  });

  final String id;
  final String groupLabel;
  final String optionLabel;
  final int price;

  factory CartModifier.fromJson(Map<String, dynamic> json) {
    return CartModifier(
      id: json['id'] as String? ?? '',
      groupLabel: json['groupLabel'] as String? ?? '',
      optionLabel: json['optionLabel'] as String? ?? '',
      price: (json['price'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'groupLabel': groupLabel,
    'optionLabel': optionLabel,
    'price': price,
  };

  @override
  String toString() => optionLabel;
}

class CartLine {
  const CartLine({
    required this.lineId,
    required this.itemId,
    required this.name,
    required this.image,
    required this.alt,
    required this.basePrice,
    required this.modifiers,
    required this.quantity,
    this.instructions = '',
    this.restaurantId = '',
    this.restaurantSlug = '',
    this.restaurantName = '',
    this.deliveryFee = 0,
    this.minOrder = 0,
    this.etaMin = 0,
    this.etaMax = 0,
    this.zones = const <String>[],
    this.stockLimit,
  });

  final String lineId;
  final String itemId;
  final String name;
  final String image;
  final String alt;
  final int basePrice;
  final List<CartModifier> modifiers;
  final int quantity;
  final String instructions;
  final String restaurantId;
  final String restaurantSlug;
  final String restaurantName;
  final int deliveryFee;
  final int minOrder;
  final int etaMin;
  final int etaMax;
  final List<String> zones;
  final int? stockLimit;

  String get signature {
    final options = modifiers.map((m) => m.optionLabel).join('|');
    return '$itemId::$options::${instructions.trim().toLowerCase()}';
  }

  String get restaurantKey =>
      restaurantSlug.isNotEmpty ? 'slug:$restaurantSlug' : 'id:$restaurantId';

  int get modifiersTotal => modifiers.fold(0, (sum, m) => sum + m.price);
  int get unitPrice => basePrice + modifiersTotal;
  int get total => unitPrice * quantity;
  bool get hasInstructions => instructions.trim().isNotEmpty;
  String get modifiersText => modifiers.map((m) => m.optionLabel).join(' · ');

  /// The menu option a chosen modifier refers to, or null if it was removed.
  static ModifierOption? _optionFor(CartModifier chosen, MenuItemModel item) {
    for (final group in item.modifiers) {
      if (group.label != chosen.groupLabel) continue;
      for (final option in group.options) {
        if (chosen.id.isNotEmpty
            ? option.id == chosen.id
            : option.label == chosen.optionLabel) {
          return option;
        }
      }
    }
    return null;
  }

  /// Why this line can no longer be ordered, or null when it is fine.
  String? problemWith(MenuItemModel? item) {
    if (item == null) return '$name is no longer on the menu.';
    if (item.isOut) return '$name is sold out.';
    if (modifiers.any((chosen) => _optionFor(chosen, item) == null)) {
      return 'An option you chose for $name is no longer available.';
    }
    return null;
  }

  /// This line with the menu's current name, prices and stock limit.
  CartLine updatedFrom(MenuItemModel item, Restaurant venue) {
    final limit = item.isLow ? item.stockLeft : null;
    return CartLine(
      lineId: lineId,
      itemId: itemId,
      name: item.name,
      image: item.image,
      alt: item.alt,
      basePrice: item.effectivePrice,
      modifiers: modifiers
          .map(
            (chosen) => CartModifier(
              id: chosen.id,
              groupLabel: chosen.groupLabel,
              optionLabel: chosen.optionLabel,
              price: _optionFor(chosen, item)?.price ?? chosen.price,
            ),
          )
          .toList(growable: false),
      quantity: limit != null && limit > 0 && quantity > limit
          ? limit
          : quantity,
      instructions: instructions,
      restaurantId: venue.id,
      restaurantSlug: venue.slug,
      restaurantName: venue.name,
      deliveryFee: venue.deliveryFee,
      minOrder: venue.minOrder,
      etaMin: venue.etaMin,
      etaMax: venue.etaMax,
      zones: venue.zones,
      stockLimit: limit,
    );
  }

  CartLine copyWith({String? lineId, int? quantity, String? instructions}) {
    return CartLine(
      lineId: lineId ?? this.lineId,
      itemId: itemId,
      name: name,
      image: image,
      alt: alt,
      basePrice: basePrice,
      modifiers: modifiers,
      quantity: quantity ?? this.quantity,
      instructions: instructions ?? this.instructions,
      restaurantId: restaurantId,
      restaurantSlug: restaurantSlug,
      restaurantName: restaurantName,
      deliveryFee: deliveryFee,
      minOrder: minOrder,
      etaMin: etaMin,
      etaMax: etaMax,
      zones: zones,
      stockLimit: stockLimit,
    );
  }

  factory CartLine.fromJson(Map<String, dynamic> json) {
    final venue = json['restaurant'] is Map
        ? Map<String, dynamic>.from(json['restaurant'] as Map)
        : json;
    return CartLine(
      lineId: json['lineId'] as String,
      itemId: json['itemId'] as String,
      name: json['name'] as String,
      image: json['image'] as String? ?? '',
      alt: json['alt'] as String? ?? '',
      basePrice: (json['basePrice'] as num?)?.toInt() ?? 0,
      modifiers: (json['modifiers'] as List? ?? const [])
          .map((item) => CartModifier.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      instructions: json['instructions'] as String? ?? '',
      restaurantId: venue['id'] as String? ?? '',
      restaurantSlug: venue['slug'] as String? ?? '',
      restaurantName: venue['name'] as String? ?? '',
      deliveryFee: (venue['deliveryFee'] as num?)?.toInt() ?? 0,
      minOrder: (venue['minOrder'] as num?)?.toInt() ?? 0,
      etaMin: (venue['etaMin'] as num?)?.toInt() ?? 0,
      etaMax: (venue['etaMax'] as num?)?.toInt() ?? 0,
      zones: (venue['zones'] as List? ?? const [])
          .map((item) => item as String)
          .toList(growable: false),
      stockLimit: (json['stockLimit'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
    'lineId': lineId,
    'itemId': itemId,
    'name': name,
    'image': image,
    'alt': alt,
    'basePrice': basePrice,
    'modifiers': modifiers.map((m) => m.toJson()).toList(),
    'quantity': quantity,
    'instructions': instructions,
    'stockLimit': stockLimit,
    'restaurant': {
      'id': restaurantId,
      'slug': restaurantSlug,
      'name': restaurantName,
      'deliveryFee': deliveryFee,
      'minOrder': minOrder,
      'etaMin': etaMin,
      'etaMax': etaMax,
      'zones': zones,
    },
  };
}

class CustomizeResult {
  const CustomizeResult({
    this.modifiers = const [],
    this.quantity = 1,
    this.instructions = '',
  });

  final List<CartModifier> modifiers;
  final int quantity;
  final String instructions;

  int get extra => modifiers.fold(0, (sum, m) => sum + m.price);
}
