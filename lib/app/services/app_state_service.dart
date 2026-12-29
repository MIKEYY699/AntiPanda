import 'package:get/get.dart';

import '../core/utils/extensions.dart';

import 'package:latlong2/latlong.dart';

import '../data/models/address.dart';
import 'storage_service.dart';

/// Favorites, recently viewed stores and saved addresses.
class AppStateService extends GetxService {
  static const _favoritesKey = 'directbite.favorites.flutter.v1';
  static const _recentKey = 'directbite.recent.flutter.v1';
  static const _addressesKey = 'directbite.addresses.flutter.v1';
  static const _selectedAddressKey = 'directbite.selectedAddress.flutter.v1';
  static const _contactNameKey = 'directbite.contactName.flutter.v1';
  static const _contactPhoneKey = 'directbite.contactPhone.flutter.v1';

  // Sample addresses that older versions of the app added to every new phone.
  static const _oldDemoAddressIds = {'addr-001', 'addr-002', 'addr-003'};

  final StorageService _storage = Get.find<StorageService>();

  final RxList<String> favorites = <String>[].obs;
  final RxList<String> recent = <String>[].obs;
  final RxList<AddressModel> addresses = <AddressModel>[].obs;
  final RxnString selectedAddressId = RxnString();
  final RxString searchQuery = ''.obs;
  final RxString customerName = ''.obs;
  final RxString customerPhone = ''.obs;

  @override
  void onInit() {
    super.onInit();

    favorites.assignAll(_storage.readStringList(_favoritesKey));
    recent.assignAll(_storage.readStringList(_recentKey));
    addresses.assignAll(
      _storage
          .readObjectList(_addressesKey)
          .map(AddressModel.fromJson)
          .toList(growable: false),
    );
    selectedAddressId.value = _storage.readString(_selectedAddressKey);
    customerName.value = _storage.readString(_contactNameKey) ?? '';
    customerPhone.value = _storage.readString(_contactPhoneKey) ?? '';

    // Remove the old sample addresses (Home / Office / Ammi's House in Lahore).
    final before = addresses.length;
    addresses.removeWhere((address) => _oldDemoAddressIds.contains(address.id));
    if (addresses.length != before) _persistAddresses();

    // Customers now start with no address and add their own.
    _ensureSelection();
  }

  AddressModel? get selectedAddress =>
      addresses.firstWhereOrNull(
        (address) => address.id == selectedAddressId.value,
      ) ??
      addresses.firstOrNull;

  bool isFavorite(String restaurantId) => favorites.contains(restaurantId);

  bool toggleFavorite(String restaurantId) {
    if (favorites.remove(restaurantId)) {
      _storage.writeStringList(_favoritesKey, favorites.toList());
      return false;
    }
    favorites.insert(0, restaurantId);
    _storage.writeStringList(_favoritesKey, favorites.toList());
    return true;
  }

  void recordViewed(String restaurantId) {
    recent.remove(restaurantId);
    recent.insert(0, restaurantId);
    if (recent.length > 8) {
      recent.removeRange(8, recent.length);
    }
    _storage.writeStringList(_recentKey, recent.toList());
  }

  void clearRecent() {
    recent.clear();
    _storage.writeStringList(_recentKey, const []);
  }

  void selectAddress(String addressId) {
    if (!addresses.any((address) => address.id == addressId)) return;
    selectedAddressId.value = addressId;
    _storage.write(_selectedAddressKey, addressId);
  }

  AddressModel addAddress({
    required String label,
    required String line,
    required String area,
    LatLng? place,
    String note = '',
  }) {
    final address = AddressModel(
      id: 'addr-${DateTime.now().microsecondsSinceEpoch}',
      label: label.trim().isEmpty ? 'Address' : label.trim(),
      line: line.trim(),
      area: area.trim(),
      note: note.trim(),
      place: place,
    );
    addresses.add(address);
    selectedAddressId.value = address.id;
    _persistAddresses();
    _storage.write(_selectedAddressKey, address.id);
    return address;
  }

  AddressModel updateAddress({
    required String id,
    required String label,
    required String line,
    required String area,
    LatLng? place,
    String note = '',
  }) {
    final index = addresses.indexWhere((address) => address.id == id);
    if (index < 0) {
      throw StateError('Address not found');
    }
    final updated = addresses[index].copyWith(
      label: label.trim().isEmpty ? 'Address' : label.trim(),
      line: line.trim(),
      area: area.trim(),
      note: note.trim(),
      place: place,
    );
    addresses[index] = updated;
    _persistAddresses();
    return updated;
  }

  void removeAddress(String id) {
    final wasSelected = selectedAddressId.value == id;
    final removed = addresses.firstWhereOrNull((address) => address.id == id);
    addresses.removeWhere((address) => address.id == id);
    if (removed?.isDefault == true && addresses.isNotEmpty) {
      addresses.assignAll(
        addresses
            .asMap()
            .entries
            .map((entry) => entry.value.copyWith(isDefault: entry.key == 0))
            .toList(growable: false),
      );
    }
    if (addresses.isEmpty) {
      selectedAddressId.value = null;
      _storage.remove(_selectedAddressKey);
    } else if (wasSelected) {
      final fallback =
          addresses.firstWhereOrNull((address) => address.isDefault) ??
          addresses.first;
      selectedAddressId.value = fallback.id;
      _storage.write(_selectedAddressKey, fallback.id);
    }
    _persistAddresses();
  }

  void setDefaultAddress(String id) {
    if (!addresses.any((address) => address.id == id)) return;
    addresses.assignAll(
      addresses
          .map((address) => address.copyWith(isDefault: address.id == id))
          .toList(growable: false),
    );
    selectedAddressId.value = id;
    _storage.write(_selectedAddressKey, id);
    _persistAddresses();
  }

  void updateContact({String? name, String? phone}) {
    if (name != null) {
      customerName.value = name;
      _storage.write(_contactNameKey, customerName.value);
    }
    if (phone != null) {
      customerPhone.value = phone;
      _storage.write(_contactPhoneKey, customerPhone.value);
    }
  }

  static bool isValidName(String name) => name.trim().length >= 2;

  static bool isValidPhone(String phone) =>
      phone.replaceAll(RegExp(r'\D'), '').length >= 10;

  bool get hasValidContact =>
      isValidName(customerName.value) && isValidPhone(customerPhone.value);

  void setSearchQuery(String query) {
    searchQuery.value = query;
  }

  void clearSearch() {
    searchQuery.value = '';
  }

  void clearAccountData() {
    favorites.clear();
    recent.clear();
    addresses.clear();
    selectedAddressId.value = null;
    searchQuery.value = '';
    customerName.value = '';
    customerPhone.value = '';

    _storage.remove(_favoritesKey);
    _storage.remove(_recentKey);
    _storage.remove(_addressesKey);
    _storage.remove(_selectedAddressKey);
    _storage.remove(_contactNameKey);
    _storage.remove(_contactPhoneKey);
  }

  void _ensureSelection() {
    if (addresses.isEmpty) {
      selectedAddressId.value = null;
      return;
    }
    final current = selectedAddressId.value;
    if (current != null && addresses.any((address) => address.id == current)) {
      return;
    }
    final fallback =
        addresses.firstWhereOrNull((address) => address.isDefault) ??
        addresses.first;
    selectedAddressId.value = fallback.id;
    _storage.write(_selectedAddressKey, fallback.id);
  }

  void _persistAddresses() {
    _storage.writeObjectList(
      _addressesKey,
      addresses.map((address) => address.toJson()).toList(),
    );
  }
}
