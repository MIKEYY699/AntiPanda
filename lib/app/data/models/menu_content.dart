import 'menu_models.dart';

class Offer {
  const Offer({
    required this.id,
    required this.title,
    required this.description,
    required this.expiresIn,
    required this.tone,
    this.code,
    this.minSpend,
  });

  final String id;
  final String title;
  final String description;
  final String expiresIn;
  final String tone;
  final String? code;
  final int? minSpend;

  factory Offer.fromJson(Map<String, dynamic> json) {
    return Offer(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      expiresIn: json['expiresIn'] as String? ?? '',
      tone: json['tone'] as String? ?? 'primary',
      code: json['code'] as String?,
      minSpend: (json['minSpend'] as num?)?.toInt(),
    );
  }
}

class Dish {
  const Dish({
    required this.id,
    required this.name,
    required this.restaurant,
    required this.restaurantSlug,
    required this.price,
    required this.image,
    required this.alt,
    required this.rating,
    required this.orders,
    this.promoPrice,
  });

  final String id;
  final String name;
  final String restaurant;
  final String restaurantSlug;
  final int price;
  final int? promoPrice;
  final String image;
  final String alt;
  final double rating;
  final String orders;

  factory Dish.fromJson(Map<String, dynamic> json) {
    return Dish(
      id: json['id'] as String,
      name: json['name'] as String,
      restaurant: json['restaurant'] as String,
      restaurantSlug: json['restaurantSlug'] as String,
      price: (json['price'] as num?)?.toInt() ?? 0,
      promoPrice: (json['promoPrice'] as num?)?.toInt(),
      image: json['image'] as String? ?? '',
      alt: json['alt'] as String? ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      orders: json['orders'] as String? ?? '',
    );
  }

  bool get hasPromo => promoPrice != null && promoPrice! < price;
  int get effectivePrice => promoPrice ?? price;
}

class RestaurantMenu {
  const RestaurantMenu({
    required this.categories,
    required this.items,
    required this.offers,
    required this.searchHint,
  });

  final List<MenuCategory> categories;
  final List<MenuItemModel> items;
  final List<Offer> offers;
  final String searchHint;

  factory RestaurantMenu.fromJson(Map<String, dynamic> json) {
    return RestaurantMenu(
      categories: (json['categories'] as List? ?? const [])
          .map((item) => MenuCategory.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      items: (json['items'] as List? ?? const [])
          .map((item) => MenuItemModel.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      offers: (json['offers'] as List? ?? const [])
          .map((item) => Offer.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      searchHint: json['searchHint'] as String? ?? 'Search the menu…',
    );
  }

  static const empty = RestaurantMenu(
    categories: [],
    items: [],
    offers: [],
    searchHint: 'Search the menu…',
  );
}
