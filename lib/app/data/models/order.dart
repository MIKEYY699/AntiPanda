import '../../core/utils/formatters.dart';

class OrderItemRecord {
  const OrderItemRecord({
    required this.name,
    required this.quantity,
    required this.total,
    required this.summary,
  });

  final String name;
  final int quantity;
  final int total;
  final String summary;

  /// The chosen options saved with an order, such as "Large · No onions".
  static String optionsFrom(dynamic modifiers) {
    if (modifiers is! List) return '';
    return modifiers
        .map(
          (option) => option is Map
              ? (option['label'] ?? option['name'] ?? '').toString()
              : option.toString(),
        )
        .where((label) => label.trim().isNotEmpty)
        .join(' · ');
  }

  factory OrderItemRecord.fromJson(Map<String, dynamic> json) {
    return OrderItemRecord(
      name: json['name'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      total: (json['total'] as num?)?.toInt() ?? 0,
      summary: json['summary'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'quantity': quantity,
    'total': total,
    'summary': summary,
  };
}

class OrderRecord {
  const OrderRecord({
    required this.reference,
    this.serverOrderId,
    required this.placedAt,
    required this.restaurantName,
    required this.restaurantSlug,
    required this.items,
    required this.subtotal,
    required this.discount,
    required this.delivery,
    required this.tax,
    required this.serviceFee,
    required this.total,
    required this.payment,
    required this.addressLabel,
    required this.addressLine,
    this.etaMin,
    this.etaMax,
    this.couponCode,
    this.status = 'delivered',
    this.rating,
    this.reviewComment,
    this.reviewDismissed = false,
  });

  final String reference;
  final String? serverOrderId;
  final DateTime placedAt;
  final String restaurantName;
  final String restaurantSlug;
  final List<OrderItemRecord> items;
  final int subtotal;
  final int discount;
  final int delivery;
  final int tax;
  final int serviceFee;
  final int total;
  final String payment;
  final String addressLabel;
  final String addressLine;
  final int? etaMin;
  final int? etaMax;
  final String? couponCode;
  final String
  status; // placed | confirmed | preparing | on_the_way | delivered | cancelled

  static const List<String> statusFlow = <String>[
    'placed',
    'confirmed',
    'preparing',
    'on_the_way',
    'delivered',
  ];
  final int? rating; // 1-5
  final String? reviewComment;
  final bool reviewDismissed;

  bool get isDelivered => status == 'delivered';
  bool get isActive => !isDelivered && status != 'cancelled';

  /// Only until the restaurant accepts it.
  bool get canCancel =>
      status == 'placed' && (serverOrderId?.isNotEmpty ?? false);
  bool get hasReview => rating != null;
  bool get needsReviewPrompt => isDelivered && !hasReview && !reviewDismissed;

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  String get itemCountLabel => plural(itemCount, 'item');

  OrderRecord copyWith({
    String? status,
    int? rating,
    String? reviewComment,
    bool? reviewDismissed,
  }) {
    return OrderRecord(
      reference: reference,
      serverOrderId: serverOrderId,
      placedAt: placedAt,
      restaurantName: restaurantName,
      restaurantSlug: restaurantSlug,
      items: items,
      subtotal: subtotal,
      discount: discount,
      delivery: delivery,
      tax: tax,
      serviceFee: serviceFee,
      total: total,
      payment: payment,
      addressLabel: addressLabel,
      addressLine: addressLine,
      etaMin: etaMin,
      etaMax: etaMax,
      couponCode: couponCode,
      status: status ?? this.status,
      rating: rating ?? this.rating,
      reviewComment: reviewComment ?? this.reviewComment,
      reviewDismissed: reviewDismissed ?? this.reviewDismissed,
    );
  }

  factory OrderRecord.fromJson(Map<String, dynamic> json) {
    return OrderRecord(
      reference: json['reference'] as String? ?? 'DB-00000',
      serverOrderId: json['serverOrderId'] as String?,
      placedAt:
          DateTime.tryParse(json['placedAt'] as String? ?? '') ??
          DateTime.now(),
      restaurantName: json['restaurantName'] as String? ?? '',
      restaurantSlug: json['restaurantSlug'] as String? ?? '',
      items: (json['items'] as List? ?? const [])
          .map((item) => OrderItemRecord.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      subtotal: (json['subtotal'] as num?)?.toInt() ?? 0,
      discount: (json['discount'] as num?)?.toInt() ?? 0,
      delivery: (json['delivery'] as num?)?.toInt() ?? 0,
      tax: (json['tax'] as num?)?.toInt() ?? 0,
      serviceFee: (json['serviceFee'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
      payment: json['payment'] as String? ?? '',
      addressLabel: json['addressLabel'] as String? ?? '',
      addressLine: json['addressLine'] as String? ?? '',
      etaMin: (json['etaMin'] as num?)?.toInt(),
      etaMax: (json['etaMax'] as num?)?.toInt(),
      couponCode: json['couponCode'] as String?,
      status: json['status'] as String? ?? 'placed',
      rating: (json['rating'] as num?)?.toInt(),
      reviewComment: json['reviewComment'] as String?,
      reviewDismissed: json['reviewDismissed'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'reference': reference,
    'serverOrderId': serverOrderId,
    'placedAt': placedAt.toIso8601String(),
    'restaurantName': restaurantName,
    'restaurantSlug': restaurantSlug,
    'items': items.map((item) => item.toJson()).toList(),
    'subtotal': subtotal,
    'discount': discount,
    'delivery': delivery,
    'tax': tax,
    'serviceFee': serviceFee,
    'total': total,
    'payment': payment,
    'addressLabel': addressLabel,
    'addressLine': addressLine,
    'etaMin': etaMin,
    'etaMax': etaMax,
    'couponCode': couponCode,
    'status': status,
    'rating': rating,
    'reviewComment': reviewComment,
    'reviewDismissed': reviewDismissed,
  };
}
