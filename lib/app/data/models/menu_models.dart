class FoodCategory {
  const FoodCategory({
    required this.id,
    required this.label,
    required this.emoji,
    required this.count,
    this.imageUrl = '',
  });

  final String id;
  final String label;
  final String emoji;
  final int count;
  final String imageUrl;

  factory FoodCategory.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    return FoodCategory(
      id: id,
      label: json['label'] as String,
      emoji: json['emoji'] as String? ?? '',
      count: (json['count'] as num?)?.toInt() ?? 0,
      imageUrl: (json['imageUrl'] as String?) ?? categoryImageFor(id),
    );
  }

  FoodCategory copyWith({int? count}) {
    return FoodCategory(
      id: id,
      label: label,
      emoji: emoji,
      count: count ?? this.count,
      imageUrl: imageUrl,
    );
  }
}

String categoryImageFor(String id) {
  const images = {
    'all': 'https://images.unsplash.com/photo-1504674900247-0877df9cc836?w=200&h=200&fit=crop&auto=format&q=70',
    'bbq': 'https://images.unsplash.com/photo-1529193591184-b1d58069ecdd?w=200&h=200&fit=crop&auto=format&q=70',
    'desi': 'https://images.unsplash.com/photo-1585937421612-70a008356fbe?w=200&h=200&fit=crop&auto=format&q=70',
    'biryani': 'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?w=200&h=200&fit=crop&auto=format&q=70',
    'burgers': 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=200&h=200&fit=crop&auto=format&q=70',
    'pizza': 'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=200&h=200&fit=crop&auto=format&q=70',
    'chinese': 'https://images.unsplash.com/photo-1526318896980-cf78c088247c?w=200&h=200&fit=crop&auto=format&q=70',
    'dessert': 'https://images.unsplash.com/photo-1551024506-0bccd828d307?w=200&h=200&fit=crop&auto=format&q=70',
    'breakfast': 'https://images.unsplash.com/photo-1533089860892-a7c6f0a88666?w=200&h=200&fit=crop&auto=format&q=70',
    'sandwich': 'https://images.unsplash.com/photo-1528735602780-2552fd46c7af?w=200&h=200&fit=crop&auto=format&q=70',
    'healthy': 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=200&h=200&fit=crop&auto=format&q=70',
    'coffee': 'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?w=200&h=200&fit=crop&auto=format&q=70',
    'wraps': 'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=200&h=200&fit=crop&auto=format&q=70',
    'italian': 'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=200&h=200&fit=crop&auto=format&q=70',
    'fast-food': 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=200&h=200&fit=crop&auto=format&q=70',
    'drinks': 'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?w=200&h=200&fit=crop&auto=format&q=70',
    'karahi': 'https://images.unsplash.com/photo-1603894584373-5ac82b2ae398?w=200&h=200&fit=crop&auto=format&q=70',
  };
  return images[id] ??
      'https://images.unsplash.com/photo-1504674900247-0877df9cc836?w=200&h=200&fit=crop&auto=format&q=70';
}

class MenuCategory {
  const MenuCategory({required this.id, required this.label});

  final String id;
  final String label;

  factory MenuCategory.fromJson(Map<String, dynamic> json) {
    return MenuCategory(
      id: json['id'] as String,
      label: json['label'] as String,
    );
  }
}

class ModifierOption {
  const ModifierOption({
    required this.id,
    required this.label,
    required this.price,
  });

  final String id;
  final String label;
  final int price;

  factory ModifierOption.fromJson(Map<String, dynamic> json) {
    return ModifierOption(
      id: json['id'] as String,
      label: json['label'] as String,
      price: (json['price'] as num?)?.toInt() ?? 0,
    );
  }
}

class ModifierGroup {
  const ModifierGroup({
    required this.id,
    required this.label,
    required this.required,
    required this.multiple,
    required this.options,
  });

  final String id;
  final String label;
  final bool required;
  final bool multiple;
  final List<ModifierOption> options;

  factory ModifierGroup.fromJson(Map<String, dynamic> json) {
    return ModifierGroup(
      id: json['id'] as String,
      label: json['label'] as String? ?? '',
      required: json['required'] as bool? ?? false,
      multiple: json['multiple'] as bool? ?? false,
      options: (json['options'] as List? ?? const [])
          .map((item) => ModifierOption.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}

class MenuItemModel {
  const MenuItemModel({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.description,
    required this.price,
    required this.image,
    required this.alt,
    required this.dietary,
    required this.allergens,
    required this.stock,
    required this.popular,
    required this.spice,
    required this.modifiers,
    this.promoPrice,
    this.stockLeft,
    this.serves,
  });

  final String id;
  final String categoryId;
  final String name;
  final String description;
  final int price;
  final int? promoPrice;
  final String image;
  final String alt;
  final List<String> dietary;
  final List<String> allergens;
  final String stock;
  final bool popular;
  final int spice;
  final int? stockLeft;
  final String? serves;
  final List<ModifierGroup> modifiers;

  factory MenuItemModel.fromJson(Map<String, dynamic> json) {
    return MenuItemModel(
      id: json['id'] as String,
      categoryId: json['categoryId'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      price: (json['price'] as num?)?.toInt() ?? 0,
      promoPrice: (json['promoPrice'] as num?)?.toInt(),
      image: json['image'] as String? ?? '',
      alt: json['alt'] as String? ?? '',
      dietary: (json['dietary'] as List? ?? const [])
          .map((item) => item as String)
          .toList(growable: false),
      allergens: (json['allergens'] as List? ?? const [])
          .map((item) => item as String)
          .toList(growable: false),
      stock: json['stock'] as String? ?? 'in',
      popular: json['popular'] as bool? ?? false,
      spice: (json['spice'] as num?)?.toInt() ?? 0,
      stockLeft: (json['stockLeft'] as num?)?.toInt(),
      serves: json['serves'] as String?,
      modifiers: (json['modifiers'] as List? ?? const [])
          .map((item) => ModifierGroup.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  bool get isVegetarian => dietary.any(
    (diet) => const {'vegetarian', 'vegan'}.contains(diet.toLowerCase()),
  );
  bool get isOut => stock == 'out';
  bool get isLow => stock == 'low';
  bool get hasPromo => promoPrice != null && promoPrice! < price;
  int get effectivePrice => promoPrice ?? price;
  int get saving => hasPromo ? price - promoPrice! : 0;
  bool get requiresChoices => modifiers.any((group) => group.required);
  bool get hasModifiers => modifiers.isNotEmpty;

  String? get stockLabel {
    if (isOut) return 'Sold out';
    if (isLow && stockLeft != null) return 'Only $stockLeft left';
    return null;
  }

  String? get spiceLabel {
    if (spice <= 0) return null;
    if (spice == 1) return 'Mild';
    if (spice == 2) return 'Medium spice';
    return 'Spicy';
  }
}
