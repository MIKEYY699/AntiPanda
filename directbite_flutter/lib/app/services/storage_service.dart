import 'dart:convert';

import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

/// Thin typed wrapper around GetStorage so persistence stays in one place.
class StorageService extends GetxService {
  final GetStorage _box = GetStorage();

  T? read<T>(String key) {
    final value = _box.read(key);
    return value is T ? value : null;
  }

  String? readString(String key) => read<String>(key);

  bool readBool(String key, {bool fallback = false}) =>
      read<bool>(key) ?? fallback;

  void write(String key, dynamic value) => _box.write(key, value);

  void remove(String key) => _box.remove(key);

  List<String> readStringList(String key) {
    final raw = _box.read(key);
    final decoded = _decode(raw);
    if (decoded is! List) return const [];
    return decoded.map((item) => item.toString()).toList(growable: false);
  }

  void writeStringList(String key, List<String> values) {
    _box.write(key, jsonEncode(values));
  }

  List<Map<String, dynamic>> readObjectList(String key) {
    final raw = _box.read(key);
    final decoded = _decode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
  }

  void writeObjectList(String key, List<Map<String, dynamic>> values) {
    _box.write(key, jsonEncode(values));
  }

  Map<String, dynamic>? readObject(String key) {
    final raw = _box.read(key);
    final decoded = _decode(raw);
    if (decoded is! Map) return null;
    return Map<String, dynamic>.from(decoded);
  }

  void writeObject(String key, Map<String, dynamic> value) {
    _box.write(key, jsonEncode(value));
  }

  dynamic _decode(dynamic raw) {
    if (raw is String && raw.isNotEmpty) {
      try {
        return jsonDecode(raw);
      } catch (_) {
        return null;
      }
    }
    return raw;
  }
}
