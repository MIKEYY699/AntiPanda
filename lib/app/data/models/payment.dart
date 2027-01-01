class PaymentMethod {
  const PaymentMethod({
    required this.id,
    required this.type,
    required this.label,
    required this.detail,
    required this.available,
    this.unavailableReason,
  });

  final String id;
  final String type;
  final String label;
  final String detail;
  final bool available;
  final String? unavailableReason;

  factory PaymentMethod.fromJson(Map<String, dynamic> json) {
    return PaymentMethod(
      id: json['id'] as String,
      type: json['type'] as String? ?? 'cod',
      label: json['label'] as String? ?? 'Cash on delivery',
      detail: json['detail'] as String? ?? '',
      available: json['available'] as bool? ?? true,
      unavailableReason: json['unavailableReason'] as String?,
    );
  }
}

class Coupon {
  const Coupon({
    required this.code,
    required this.kind,
    required this.value,
    required this.description,
    this.maxDiscount,
    this.minSpend,
    this.restaurantId,
    this.maxUsesPerCustomer,
  });

  final String code;
  final String kind;
  final int value;
  final int? maxDiscount;
  final int? minSpend;
  final String description;
  final String? restaurantId;

  /// Null when one customer may use it as often as they like.
  final int? maxUsesPerCustomer;

  factory Coupon.fromJson(Map<String, dynamic> json) {
    return Coupon(
      code: json['code'] as String,
      kind: json['kind'] as String? ?? 'fixed',
      value: (json['value'] as num?)?.toInt() ?? 0,
      maxDiscount: (json['maxDiscount'] as num?)?.toInt(),
      minSpend: (json['minSpend'] as num?)?.toInt(),
      description: json['description'] as String? ?? '',
      restaurantId: json['restaurantId'] as String?,
      maxUsesPerCustomer: (json['maxUsesPerCustomer'] as num?)?.toInt(),
    );
  }

  bool get isPercent => kind == 'percent';

  int discountFor(int subtotal) {
    if (subtotal <= 0) return 0;
    final minimum = minSpend ?? 0;
    if (subtotal < minimum) return 0;
    if (isPercent) {
      final raw = ((subtotal * value) / 100).round();
      final cap = maxDiscount ?? subtotal;
      return raw.clamp(0, cap).toInt();
    }
    return value.clamp(0, subtotal).toInt();
  }

  String get requirementLabel {
    if (minSpend == null) return 'No minimum spend';
    return 'Min spend Rs $minSpend';
  }
}
