import 'dart:convert';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/utils/extensions.dart';
import '../models/address.dart';
import '../models/menu_content.dart';
import '../models/menu_models.dart';
import '../models/payment.dart';
import '../models/restaurant.dart';

class DemoRepository extends GetxService {
  static const _assetPath = 'assets/data/demo_data.json';

  final RxBool ready = false.obs;
  final RxnString error = RxnString();
  final RxInt revision = 0.obs;
  final RxList<Restaurant> restaurants = <Restaurant>[].obs;
  final RxList<FoodCategory> categories = <FoodCategory>[].obs;
  final RxList<Dish> popularDishes = <Dish>[].obs;
  final RxList<Offer> offers = <Offer>[].obs;
  final RxList<AddressModel> seedAddresses = <AddressModel>[].obs;
  final RxList<PaymentMethod> paymentMethods = <PaymentMethod>[].obs;
  final RxList<Coupon> coupons = <Coupon>[].obs;

  final Map<String, RestaurantMenu> _menus = {};

  /// The last rows of each table, so one change does not reload all of them.
  final Map<String, List<Map<String, dynamic>>> _rows = {};

  /// IDs of rows that changed since the last refresh, by table.
  final Map<String, Set<String>> _changed = {};
  Future<void> _refreshing = Future.value();
  RealtimeChannel? _catalogChannel;
  Timer? _catalogRefreshTimer;
  Timer? _retryTimer;
  Future<void>? _loading;
  bool _loadAgain = false;

  static const _retryDelay = Duration(seconds: 5);

  @override
  void onInit() {
    super.onInit();
    load();
  }

  @override
  void onClose() {
    _catalogRefreshTimer?.cancel();
    _retryTimer?.cancel();
    final channel = _catalogChannel;
    if (channel != null) {
      try {
        Supabase.instance.client.removeChannel(channel);
      } catch (_) {}
    }
    super.onClose();
  }

  bool get usesSupabase {
    try {
      Supabase.instance.client;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> load({bool force = false}) async {
    if (ready.value && !force) return;
    final running = _loading;
    if (running != null) {
      // Something changed while loading, so load once more afterwards.
      _loadAgain = _loadAgain || force;
      return running;
    }
    final loading = _loadUntilCurrent();
    _loading = loading;
    try {
      await loading;
    } finally {
      _loading = null;
    }
  }

  Future<void> _loadUntilCurrent() async {
    do {
      _loadAgain = false;
      await _loadOnce();
    } while (_loadAgain);
  }

  Future<void> _loadOnce() async {
    _retryTimer?.cancel();
    try {
      if (usesSupabase) {
        await _loadSupabase();
      } else {
        await _loadAsset();
      }
      error.value = null;
      ready.value = true;
      if (usesSupabase) _subscribeToCatalogChanges();
    } catch (_) {
      // Screens keep showing the last loaded menu, if there is one.
      error.value =
          'Check your internet connection. The menu will load by itself when '
          'you are back online.';
      _retryTimer = Timer(_retryDelay, () => load(force: true));
    }
  }

  Future<void> _loadAsset() async {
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
    revision.value++;
  }

  Future<void> _loadSupabase() async {
    final client = Supabase.instance.client;
    final tables = _tableOrder.keys.toList();
    final results = await Future.wait([
      for (final table in tables) _query(client, table),
    ]).timeout(_timeout);
    for (final (index, table) in tables.indexed) {
      _rows[table] = results[index];
    }
    await _showRows();
  }

  static const _timeout = Duration(seconds: 20);

  /// Every table the menu needs, and the order to show its rows in.
  static const _tableOrder = <String, List<({String column, bool ascending})>>{
    'categories': [(column: 'sort_order', ascending: true)],
    'restaurants': [
      (column: 'priority', ascending: false),
      (column: 'created_at', ascending: true),
      (column: 'sort_order', ascending: true),
    ],
    'menu_categories': [(column: 'sort_order', ascending: true)],
    'menu_items': [(column: 'sort_order', ascending: true)],
    'offers': [
      (column: 'priority', ascending: false),
      (column: 'sort_order', ascending: true),
    ],
    'coupons': [],
    'payment_methods': [(column: 'sort_order', ascending: true)],
  };

  /// All rows of [table], or only those with one of the [ids].
  Future<List<Map<String, dynamic>>> _query(
    SupabaseClient client,
    String table, {
    Set<String>? ids,
  }) {
    final rows = client.from(table).select();
    PostgrestTransformBuilder<List<Map<String, dynamic>>> query = ids == null
        ? rows
        : rows.inFilter('id', ids.toList());
    for (final order in _tableOrder[table]!) {
      query = query.order(order.column, ascending: order.ascending);
    }
    return query;
  }

  /// Loads only what changed. Restaurants always come along: the app hears
  /// nothing when one is paused, and it is one small request.
  Future<void> _refreshChanged() async {
    await _loading;
    final changed = {..._changed};
    _changed.clear();
    if (changed.isEmpty) return;
    try {
      final client = Supabase.instance.client;
      // Very long lists of IDs do not fit in one request.
      final byId = {
        for (final entry in changed.entries)
          if (entry.key != 'restaurants' && entry.value.length <= 50)
            entry.key: entry.value,
      };
      final tables = {
        'restaurants',
        ...changed.keys,
        // A deal and its code are saved together, but codes send no updates.
        if (changed.containsKey('offers')) 'coupons',
      }.toList();
      final results = await Future.wait([
        for (final table in tables) _query(client, table, ids: byId[table]),
      ]).timeout(_timeout);
      for (final (index, table) in tables.indexed) {
        final ids = byId[table];
        _rows[table] = ids == null
            ? results[index]
            : mergeRows(table, _rows[table] ?? const [], ids, results[index]);
      }
      await _showRows();
    } catch (_) {
      await load(force: true); // also shows the problem and tries again
    }
  }

  /// [current] with the rows in [ids] replaced by [fresh]. An ID that is not
  /// in [fresh] was deleted or hidden, so it goes away.
  @visibleForTesting
  static List<Map<String, dynamic>> mergeRows(
    String table,
    List<Map<String, dynamic>> current,
    Set<String> ids,
    List<Map<String, dynamic>> fresh,
  ) {
    final byId = {for (final row in fresh) row['id'].toString(): row};
    final result = <Map<String, dynamic>>[];
    for (final row in current) {
      final id = row['id'].toString();
      final updated = ids.contains(id) ? byId.remove(id) : row;
      if (updated != null) result.add(updated);
    }
    result.addAll(byId.values);
    // Keeps rows with the same position in the order they already had.
    mergeSort(result, compare: (a, b) => _compareRows(table, a, b));
    return result;
  }

  static int _compareRows(
    String table,
    Map<String, dynamic> a,
    Map<String, dynamic> b,
  ) {
    for (final order in _tableOrder[table]!) {
      final x = a[order.column] as Comparable<dynamic>?;
      final y = b[order.column] as Comparable<dynamic>?;
      // The database puts empty values last, or first when descending.
      final result = x == null || y == null
          ? (x == null ? 1 : 0) - (y == null ? 1 : 0)
          : x.compareTo(y);
      if (result != 0) return order.ascending ? result : -result;
    }
    return 0;
  }

  Future<void> _showRows() async {
    List<Map<String, dynamic>> rows(String table) => _rows[table] ?? const [];
    final categoryRows = rows('categories');
    final restaurantRows = rows('restaurants');
    final menuCategoryRows = rows('menu_categories');
    final menuItemRows = rows('menu_items');
    final offerRows = rows('offers');
    final couponRows = rows('coupons');
    final paymentRows = rows('payment_methods');

    categories.assignAll(
      categoryRows.map((row) {
        final data = row;
        final id = data['id'] as String;
        return FoodCategory(
          id: id,
          label: data['label'] as String,
          emoji: data['emoji'] as String? ?? '',
          count: 0,
          imageUrl: categoryImageFor(id),
        );
      }),
    );

    restaurants.assignAll(
      restaurantRows.map((row) => _restaurantFromSupabase(row)),
    );
    categories.assignAll(withMissingCuisines(categories, restaurants));

    final menus = <String, RestaurantMenu>{};
    for (final restaurant in restaurants) {
      menus[restaurant.id] = const RestaurantMenu(
        categories: [],
        items: [],
        offers: [],
        searchHint: 'Search the menu…',
      );
    }

    for (final row in menuCategoryRows) {
      final data = row;
      final restaurantId = data['restaurant_id'] as String?;
      if (restaurantId == null) continue;
      final current = menus[restaurantId];
      if (current == null) continue;
      final names = [
        ...current.categories,
        MenuCategory(id: data['id'] as String, label: data['label'] as String),
      ];
      menus[restaurantId] = RestaurantMenu(
        categories: names,
        items: current.items,
        offers: current.offers,
        searchHint: names.isEmpty
            ? current.searchHint
            : 'Search ${names.take(3).map((item) => item.label.toLowerCase()).join(', ')}…',
      );
    }

    for (final row in menuItemRows) {
      final data = row;
      final restaurantId = data['restaurant_id'] as String?;
      if (restaurantId == null) continue;
      final current = menus[restaurantId];
      if (current == null) continue;
      menus[restaurantId] = RestaurantMenu(
        categories: current.categories,
        items: [...current.items, _menuItemFromSupabase(data)],
        offers: current.offers,
        searchHint: current.searchHint,
      );
    }

    for (final row in offerRows) {
      final data = row;
      final restaurantId = data['restaurant_id'] as String?;
      if (restaurantId == null) continue;
      final current = menus[restaurantId];
      if (current == null) continue;
      menus[restaurantId] = RestaurantMenu(
        categories: current.categories,
        items: current.items,
        offers: [...current.offers, _offerFromSupabase(data)],
        searchHint: current.searchHint,
      );
    }

    _menus
      ..clear()
      ..addAll(menus);

    // Popular dishes = dishes owners marked "Popular dish" in the owner app.
    final popular = <Dish>[];
    for (final restaurant in restaurants) {
      if (restaurant.isClosed) continue;
      final items = menus[restaurant.id]?.items ?? const <MenuItemModel>[];
      for (final item in items) {
        if (!item.popular || item.stock == 'out') continue;
        popular.add(
          Dish(
            id: item.id,
            name: item.name,
            restaurant: restaurant.name,
            restaurantSlug: restaurant.slug,
            price: item.price,
            promoPrice: item.promoPrice,
            image: item.image,
            alt: item.alt.isEmpty ? item.name : item.alt,
            rating: 0, // no real dish ratings exist, so none are shown
            orders: '',
          ),
        );
      }
    }
    popularDishes.assignAll(popular.take(12));

    offers.assignAll(offerRows.map((row) => _offerFromSupabase(row)));

    coupons.assignAll(
      couponRows.where((row) => row['active'] != false).map((row) {
        final data = row;
        return Coupon(
          code: data['code'] as String,
          kind: data['kind'] as String? ?? 'fixed',
          value: (data['value'] as num?)?.toInt() ?? 0,
          maxDiscount: (data['max_discount'] as num?)?.toInt(),
          minSpend: (data['min_spend'] as num?)?.toInt() ?? 0,
          description: data['description'] as String? ?? '',
          restaurantId: data['restaurant_id'] as String?,
          maxUsesPerCustomer: (data['max_uses_per_customer'] as num?)
              ?.toInt(),
        );
      }),
    );

    paymentMethods.assignAll(
      paymentRows.map((row) {
        final data = row;
        return PaymentMethod(
          id: data['id'] as String,
          type: data['type'] as String? ?? 'cod',
          label: data['label'] as String,
          detail: data['detail'] as String? ?? '',
          available: data['available'] as bool? ?? true,
          unavailableReason: data['unavailable_reason'] as String?,
        );
      }),
    );

    if (seedAddresses.isEmpty) {
      await _loadAssetAddresses();
    }
    revision.value++;
  }

  Future<void> _loadAssetAddresses() async {
    final raw = await rootBundle.loadString(_assetPath);
    final json = jsonDecode(raw) as Map<String, dynamic>;
    seedAddresses.assignAll(
      (json['addresses'] as List? ?? const []).map(
        (item) => AddressModel.fromJson(item as Map<String, dynamic>),
      ),
    );
  }

  /// Owners can pick cuisines that have no row in the categories table.
  /// Adding them here means every restaurant can be found by its cuisine.
  static List<FoodCategory> withMissingCuisines(
    List<FoodCategory> categories,
    List<Restaurant> restaurants,
  ) {
    final result = [...categories];
    final known = {for (final item in categories) item.label.toLowerCase()};
    for (final restaurant in restaurants) {
      for (final cuisine in restaurant.cuisines) {
        final label = cuisine.trim();
        if (label.isEmpty || !known.add(label.toLowerCase())) continue;
        final id = label.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
        result.add(
          FoodCategory(
            id: 'cuisine-$id',
            label: label,
            emoji: '',
            count: 0,
            imageUrl: categoryImageFor(id),
          ),
        );
      }
    }
    return result;
  }

  Restaurant _restaurantFromSupabase(Map<String, dynamic> data) {
    return Restaurant(
      id: data['id'] as String,
      name: data['name'] as String,
      slug: data['slug'] as String,
      cuisines: (data['cuisines'] as List? ?? const [])
          .map((item) => item.toString())
          .toList(growable: false),
      rating: (data['rating'] as num?)?.toDouble() ?? 0,
      reviewCount: (data['review_count'] as num?)?.toInt() ?? 0,
      etaMin: (data['eta_min'] as num?)?.toInt() ?? 0,
      etaMax: (data['eta_max'] as num?)?.toInt() ?? 0,
      deliveryFee: (data['delivery_fee'] as num?)?.toInt() ?? 0,
      minOrder: (data['min_order'] as num?)?.toInt() ?? 0,
      status: data['status'] as String? ?? 'open',
      verified: data['verified'] as bool? ?? false,
      image: data['image'] as String? ?? '',
      alt: data['alt'] as String? ?? data['name'] as String,
      offer: data['offer'] as String?,
      priceTier: (data['price_tier'] as num?)?.toInt() ?? 2,
      zones: (data['zones'] as List? ?? const [])
          .map((item) => item.toString())
          .toList(growable: false),
      closesAt: data['closes_at'] as String? ?? '',
      opensAt: Restaurant.cleanOpensAt(data['opens_at'] as String?),
      priority: (data['priority'] as num?)?.toInt() ?? 0,
      taxPercent:
          (data['tax_percent'] as num?)?.toInt() ??
          Restaurant.defaultTaxPercent,
    );
  }

  MenuItemModel _menuItemFromSupabase(Map<String, dynamic> data) {
    final modifiers = (data['modifiers'] as List? ?? const [])
        .map(
          (item) =>
              ModifierGroup.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(growable: false);
    return MenuItemModel(
      id: data['id'] as String,
      categoryId: data['category_id'] as String,
      name: data['name'] as String,
      description: data['description'] as String? ?? '',
      price: (data['price'] as num?)?.toInt() ?? 0,
      promoPrice: (data['promo_price'] as num?)?.toInt(),
      image: data['image'] as String? ?? '',
      alt: data['alt'] as String? ?? data['name'] as String,
      dietary: (data['dietary'] as List? ?? const [])
          .map((item) => item.toString())
          .toList(growable: false),
      allergens: (data['allergens'] as List? ?? const [])
          .map((item) => item.toString())
          .toList(growable: false),
      stock: data['stock'] as String? ?? 'in',
      stockLeft: (data['stock_left'] as num?)?.toInt(),
      popular: data['popular'] as bool? ?? false,
      spice: (data['spice'] as num?)?.toInt() ?? 0,
      serves: data['serves'] as String?,
      modifiers: modifiers,
    );
  }

  Offer _offerFromSupabase(Map<String, dynamic> data) {
    return Offer(
      id: data['id'] as String,
      title: data['title'] as String,
      description: data['description'] as String? ?? '',
      expiresIn: data['expires_in'] as String? ?? '',
      tone: data['tone'] as String? ?? 'primary',
      code: data['code'] as String?,
      minSpend: (data['min_spend'] as num?)?.toInt(),
    );
  }

  void _subscribeToCatalogChanges() {
    if (_catalogChannel != null) return;
    try {
      var channel = Supabase.instance.client.channel('flutter-catalog-live');
      for (final table in [
        'restaurants',
        'menu_categories',
        'menu_items',
        'offers',
      ]) {
        channel = channel.onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          callback: (payload) {
            final id = payload.newRecord['id'] ?? payload.oldRecord['id'];
            if (id == null) return;
            _changed.putIfAbsent(table, () => {}).add(id.toString());
            _catalogRefreshTimer?.cancel();
            _catalogRefreshTimer = Timer(
              const Duration(milliseconds: 800),
              // One at a time, so an older answer never replaces a newer one.
              () => _refreshing = _refreshing.then((_) => _refreshChanged()),
            );
          },
        );
      }
      var connectedBefore = false;
      _catalogChannel = channel.subscribe((status, _) {
        if (status != RealtimeSubscribeStatus.subscribed) return;
        // Back after a pause, for example in the background: catch up.
        if (connectedBefore) load(force: true);
        connectedBefore = true;
      });
    } catch (_) {
      _catalogChannel = null;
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
