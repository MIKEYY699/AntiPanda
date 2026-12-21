import 'package:get/get.dart';

import '../core/utils/extensions.dart';
import '../data/models/address.dart';
import '../data/repositories/demo_repository.dart';
import 'storage_service.dart';

/// Favorites, recently viewed stores and saved addresses.
class AppStateService extends GetxService {
  static const _favoritesKey = 'directbite.favorites.flutter.v1';
  static const _recentKey = 'directbite.recent.flutter.v1';
  static const _addressesKey = 'directbite.addresses.flutter.v1';
  static const _selectedAddressKey = 'directbite.selectedAddress.flutter.v1';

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

    final repository = Get.find<DemoRepository>();
    if (repository.ready.value) {
      _seedAddresses(repository);
    } else {
      ever(repository.ready, (isReady) {
        if (isReady == true) _seedAddresses(repository);
      });
    }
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
    String note = '',
  }) {
    final address = AddressModel(
      id: 'addr-${DateTime.now().microsecondsSinceEpoch}',
      label: label.trim().isEmpty ? 'Address' : label.trim(),
      line: line.trim(),
      area: area.trim(),
      note: note.trim(),
    );
    addresses.add(address);
    selectedAddressId.value = address.id;
    _persistAddresses();
    _storage.write(_selectedAddressKey, address.id);
    return address;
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

  bool get hasValidContact =>
      customerName.value.trim().length >= 2 &&
      customerPhone.value.replaceAll(RegExp(r'\D'), '').length >= 10;

  void setSearchQuery(String query) {
    searchQuery.value = query;
  }

  void clearSearch() {
    searchQuery.value = '';
  }

  void _seedAddresses(DemoRepository repository) {
    if (addresses.isNotEmpty) return;
    final seeds = repository.seedAddresses;
    if (seeds.isEmpty) return;
    addresses.assignAll(seeds.map((address) => address.copyWith()));
    _ensureSelection();
    _persistAddresses();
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
