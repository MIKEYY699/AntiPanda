import 'package:latlong2/latlong.dart';

class AddressModel {
  const AddressModel({
    required this.id,
    required this.label,
    required this.line,
    required this.area,
    required this.note,
    this.place,
    this.isDefault = false,
  });

  final String id;
  final String label;
  final String line;
  final String area;
  final String note;

  /// Where it is on the map. Addresses from older versions have none.
  final LatLng? place;
  final bool isDefault;

  factory AddressModel.fromJson(Map<String, dynamic> json) {
    final lat = json['lat'] as num?, lng = json['lng'] as num?;
    return AddressModel(
      id: json['id'] as String,
      label: json['label'] as String? ?? 'Home',
      line: json['line'] as String? ?? '',
      area: json['area'] as String? ?? '',
      note: json['note'] as String? ?? '',
      place: lat == null || lng == null
          ? null
          : LatLng(lat.toDouble(), lng.toDouble()),
      isDefault: json['isDefault'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'line': line,
    'area': area,
    'note': note,
    'lat': place?.latitude,
    'lng': place?.longitude,
    'isDefault': isDefault,
  };

  AddressModel copyWith({
    String? id,
    String? label,
    String? line,
    String? area,
    String? note,
    LatLng? place,
    bool? isDefault,
  }) {
    return AddressModel(
      id: id ?? this.id,
      label: label ?? this.label,
      line: line ?? this.line,
      area: area ?? this.area,
      note: note ?? this.note,
      place: place ?? this.place,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  String get fullLine => '$line, $area';

  /// The address as the restaurant sees it, including the delivery note.
  String get lineForRestaurant {
    final extra = note.trim().replaceAll(RegExp(r'\s+'), ' ');
    return extra.isEmpty ? fullLine : '$fullLine (Note: $extra)';
  }
}
