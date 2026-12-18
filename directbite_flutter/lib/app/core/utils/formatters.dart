import 'package:intl/intl.dart';

final NumberFormat _moneyFormatter = NumberFormat('#,##0', 'en_US');

String money(num value) => 'Rs ${_moneyFormatter.format(value)}';

String compactCount(num value) {
  if (value >= 1000000) {
    final n = value / 1000000;
    return '${_trim(n)}m';
  }
  if (value >= 1000) {
    final n = value / 1000;
    return '${_trim(n)}k';
  }
  return value.toString();
}

String _trim(double value) {
  final fixed = value.toStringAsFixed(1);
  return fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed;
}

String ratingText(num value) => value.toStringAsFixed(1);

String priceTierLabel(int tier) =>
    List.filled(tier.clamp(1, 3), 'Rs').join(' ');

String twoDigits(int value) => value.toString().padLeft(2, '0');

String greeting([DateTime? at]) {
  final hour = (at ?? DateTime.now()).hour;
  if (hour < 5) return 'Late night cravings?';
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  return 'Good evening';
}

/// Time remaining until the next midnight, formatted as HH:MM:SS.
String countdownToMidnight([DateTime? now]) {
  final current = now ?? DateTime.now();
  final midnight = DateTime(current.year, current.month, current.day + 1);
  final remaining = midnight.difference(current);
  final seconds = remaining.inSeconds.clamp(0, 86400);
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  return '${twoDigits(h)}:${twoDigits(m)}:${twoDigits(s)}';
}

String orderReference([DateTime? at]) {
  final now = at ?? DateTime.now();
  final tail = now.millisecondsSinceEpoch.toString();
  final suffix = tail.substring(tail.length - 5);
  return 'DB-${twoDigits(now.day)}${twoDigits(now.month)}-$suffix';
}

String plural(int count, String word) {
  return '$count $word${count == 1 ? '' : 's'}';
}

String etaLabel(int min, int max) => min == max ? '$min min' : '$min–$max min';

String deliveryFeeLabel(int fee) =>
    fee == 0 ? 'Free delivery' : 'Rs $fee delivery';

/// Short fee value used inside receipts and cards ("Free" or "Rs 120").
String feeValueLabel(int fee) => fee == 0 ? 'Free' : money(fee);
