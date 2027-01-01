import '../../core/utils/formatters.dart';

class Restaurant {
  const Restaurant({
    required this.id,
    required this.name,
    required this.slug,
    required this.cuisines,
    required this.rating,
    required this.reviewCount,
    required this.etaMin,
    required this.etaMax,
    required this.deliveryFee,
    required this.minOrder,
    required this.status,
    required this.verified,
    required this.image,
    required this.alt,
    required this.priceTier,
    required this.zones,
    required this.closesAt,
    this.offer,
    this.opensAt,
    this.priority = 0,
    this.taxPercent = defaultTaxPercent,
  });

  /// Used until the restaurant has chosen its own.
  static const defaultTaxPercent = 16;

  final String id;
  final String name;
  final String slug;
  final List<String> cuisines;
  final double rating;
  final int reviewCount;
  final int etaMin;
  final int etaMax;
  final int deliveryFee;
  final int minOrder;
  final String status;
  final bool verified;
  final String image;
  final String alt;
  final String? offer;
  final int priceTier;
  final List<String> zones;
  final String closesAt;
  final String? opensAt;

  /// GST the restaurant adds to an order, in whole percent.
  final int taxPercent;
  final int priority; // set by the admin: higher number = shown first

  factory Restaurant.fromJson(Map<String, dynamic> json) {
    return Restaurant(
      id: json['id'] as String,
      name: json['name'] as String,
      slug: json['slug'] as String,
      cuisines: (json['cuisines'] as List? ?? const [])
          .map((item) => item as String)
          .toList(growable: false),
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
      etaMin: (json['etaMin'] as num?)?.toInt() ?? 0,
      etaMax: (json['etaMax'] as num?)?.toInt() ?? 0,
      deliveryFee: (json['deliveryFee'] as num?)?.toInt() ?? 0,
      minOrder: (json['minOrder'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? 'open',
      verified: json['verified'] as bool? ?? false,
      image: json['image'] as String? ?? '',
      alt: json['alt'] as String? ?? '',
      offer: json['offer'] as String?,
      priceTier: (json['priceTier'] as num?)?.toInt() ?? 2,
      zones: (json['zones'] as List? ?? const [])
          .map((item) => item as String)
          .toList(growable: false),
      closesAt: json['closesAt'] as String? ?? '',
      opensAt: cleanOpensAt(json['opensAt'] as String?),
      priority: (json['priority'] as num?)?.toInt() ?? 0,
      taxPercent: (json['taxPercent'] as num?)?.toInt() ?? defaultTaxPercent,
    );
  }

  /// Some rows store "Opens 6:30 AM" instead of "6:30 AM"; screens add "Opens".
  static String? cleanOpensAt(String? value) {
    final text = (value ?? '').trim().replaceFirst(
      RegExp(r'^opens\s+', caseSensitive: false),
      '',
    );
    return text.isEmpty ? null : text;
  }

  bool get isClosed => status == 'closed';
  bool get isOpen => status != 'closed';
  bool get isBusy => status == 'busy';
  bool get hasOffer => (offer ?? '').trim().isNotEmpty;

  String get eta => etaLabel(etaMin, etaMax);
  String get feeLabel => deliveryFeeLabel(deliveryFee);
  String get priceLevel => priceTierLabel(priceTier);
  String get cuisinesText => cuisines.join(' · ');
  String get ratingLabel => ratingText(rating);
  String get reviewLabel => '${compactCount(reviewCount)} reviews';
  String get minimumLabel => 'Min ${money(minOrder)}';

  String get statusLabel {
    if (isClosed) {
      final opens = opensAt?.trim();
      return opens == null || opens.isEmpty
          ? 'Closed'
          : 'Closed · opens $opens';
    }
    if (isBusy) return 'Busy right now';
    return 'Open until $closesAt';
  }
}
