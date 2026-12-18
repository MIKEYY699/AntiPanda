import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/utils/extensions.dart';
import '../models/address.dart';
import '../models/menu_content.dart';
import '../models/menu_models.dart';
import '../models/payment.dart';
import '../models/restaurant.dart';

/// Loads the demo catalogue once and exposes it to every controller.
class DemoRepository extends GetxService {
  static const _assetPath = 'assets/data/demo_data.json';

  final RxBool ready = false.obs;
  final RxnString error = RxnString();

  final RxList<Restaurant> restaurants = <Restaurant>[].obs;
  final RxList<FoodCategory> categories = <FoodCategory>[].obs;
  final RxList<Dish> popularDishes = <Dish>[].obs;
  final RxList<Offer> offers = <Offer>[].obs;
  final RxList<AddressModel> seedAddresses = <AddressModel>[].obs;
  final RxList<PaymentMethod> paymentMethods = <PaymentMethod>[].obs;
  final RxList<Coupon> coupons = <Coupon>[].obs;

  final Map<String, RestaurantMenu> _menus = {};

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    if (ready.value) return;
    error.value = null;
    try {
      final raw = await rootBundle.loadString(_assetPath);
      final json = jsonDecode(raw) as Map<String, dynamic>;

      restaurants.assignAll(
        (json['restaurants'] as List? ?? const []).map(
          (item) => Restaurant.fromJson(item as Map<String, dynamic>),
        ),
      );
      categories.assignAll(
        (json['categories'] as List? ?? const []).map(
          (item) => FoodCategory.fromJson(item as Map<String, dynamic>),
        ),
      );
      popularDishes.assignAll(
        (json['popularDishes'] as List? ?? const []).map(
          (item) => Dish.fromJson(item as Map<String, dynamic>),
        ),
      );
      offers.assignAll(
        (json['offers'] as List? ?? const []).map(
          (item) => Offer.fromJson(item as Map<String, dynamic>),
        ),
      );
      seedAddresses.assignAll(
        (json['addresses'] as List? ?? const []).map(
          (item) => AddressModel.fromJson(item as Map<String, dynamic>),
        ),
      );
      paymentMethods.assignAll(
        (json['paymentMethods'] as List? ?? const []).map(
          (item) => PaymentMethod.fromJson(item as Map<String, dynamic>),
        ),
      );
      coupons.assignAll(
        (json['coupons'] as List? ?? const []).map(
          (item) => Coupon.fromJson(item as Map<String, dynamic>),
        ),
      );

      _menus
        ..clear()
        ..addAll(
          (json['menus'] as Map<String, dynamic>? ?? const {}).map(
            (key, value) => MapEntry(
              key,
              RestaurantMenu.fromJson(value as Map<String, dynamic>),
            ),
          ),
        );

      ready.value = true;
    } catch (_) {
      error.value = 'The demo catalogue could not be loaded.';
    }
  }

  List<FoodCategory> get categoriesWithCounts {
    return categories
        .map((category) {
          if (category.id == 'all') {
            return category.copyWith(count: restaurants.length);
          }
          final count = restaurants.countWhere(
            (restaurant) => restaurant.cuisines.any(
              (cuisine) =>
                  cuisine.toLowerCase() == category.label.toLowerCase(),
            ),
          );
          return category.copyWith(count: count);
        })
        .toList(growable: false);
  }

  int countForCategory(String categoryId) {
    if (categoryId == 'all') return restaurants.length;
    final category = categories.firstWhereOrNull(
      (item) => item.id == categoryId,
    );
    if (category == null) return restaurants.length;
    return restaurants.countWhere(
      (restaurant) => restaurant.cuisines.any(
        (cuisine) => cuisine.toLowerCase() == category.label.toLowerCase(),
      ),
    );
  }

  Restaurant? byId(String? id) {
    if (id == null) return null;
    return restaurants.firstWhereOrNull((restaurant) => restaurant.id == id);
  }

  Restaurant? bySlug(String? slug) {
    if (slug == null) return null;
    return restaurants.firstWhereOrNull(
      (restaurant) => restaurant.slug == slug,
    );
  }

  RestaurantMenu menuFor(String restaurantId) {
    return _menus[restaurantId] ?? RestaurantMenu.empty;
  }

  int itemCountFor(String restaurantId) => menuFor(restaurantId).items.length;

  List<Restaurant> get offerRestaurants =>
      restaurants.where((restaurant) => restaurant.hasOffer).toList();

  Restaurant? get smashHouse => bySlug('smash-house-burgers');

  Restaurant? get haveli => bySlug('haveli-karahi-point');

  Coupon? couponByCode(String code) {
    final normalized = code.trim().toUpperCase();
    return coupons.firstWhereOrNull(
      (coupon) => coupon.code.toUpperCase() == normalized,
    );
  }
}
