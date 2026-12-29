import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/app_sheets.dart';
import '../../../core/utils/extensions.dart';
import '../../../data/models/address.dart';
import '../../../data/models/menu_content.dart';
import '../../../data/models/menu_models.dart';
import '../../../data/models/restaurant.dart';
import '../../../data/repositories/demo_repository.dart';
import '../../../routes/app_routes.dart';
import '../../../services/app_state_service.dart';
import '../../../services/cart_service.dart';
import '../../../shared/sheets/address_sheet.dart';
import '../../shell/controllers/shell_controller.dart';

class HomeController extends GetxController {
  final DemoRepository repo = Get.find<DemoRepository>();
  final AppStateService appState = Get.find<AppStateService>();
  final CartService cart = Get.find<CartService>();

  final activeCategory = 'all'.obs;
  final openNowOnly = false.obs;
  final offersOnly = false.obs;
  final minRating = 0.0.obs;
  final maxTier = 3.obs;
  final sortBy = 'recommended'.obs;
  final searchController = TextEditingController();

  static const sortOptions = <String, String>{
    'recommended': 'Recommended',
    'rating': 'Top rated',
    'eta': 'Fastest delivery',
    'fee': 'Lowest delivery fee',
  };

  @override
  void onInit() {
    super.onInit();
    searchController.text = appState.searchQuery.value;
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }

  // The error screen is only for when there is no menu to show at all.
  String? get loadError => repo.ready.value ? null : repo.error.value;
  bool get isLoading => !repo.ready.value && loadError == null;
  int get acceptingCount =>
      repo.restaurants.countWhere((restaurant) => restaurant.isOpen);
  int get totalCount => repo.restaurants.length;
  int get liveOfferCount => repo.offerRestaurants.length;

  int get averageEta {
    final open = repo.restaurants
        .where((restaurant) => restaurant.isOpen)
        .toList(growable: false);
    if (open.isEmpty) return 0;
    final total = open.fold<int>(0, (sum, item) => sum + item.etaMin);
    return (total / open.length).round();
  }

  AddressModel? get address => appState.selectedAddress;
  String get query => appState.searchQuery.value.trim();

  bool get hasActiveFilters =>
      activeCategory.value != 'all' ||
      openNowOnly.value ||
      offersOnly.value ||
      minRating.value > 0 ||
      sortBy.value != 'recommended' ||
      maxTier.value != 3 ||
      query.isNotEmpty;

  List<FoodCategory> get categories => repo.categoriesWithCounts;

  // The big banner shows the best real deal: the first restaurant that has an offer.
  Restaurant? get heroRestaurant => dealRestaurants.firstOrNull;

  Offer? get heroOffer {
    final hero = heroRestaurant;
    if (hero == null) return null;
    final menuOffer = repo.menuFor(hero.id).offers.firstOrNull;
    if (menuOffer != null) return menuOffer;
    return Offer(
      id: 'hero-${hero.id}',
      title: hero.offer ?? '',
      description: '',
      expiresIn: '',
      tone: 'primary',
    );
  }

  List<Restaurant> get dealRestaurants {
    final list = repo.offerRestaurants.toList();
    list.sort((a, b) {
      if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
      if (a.priority != b.priority) return b.priority.compareTo(a.priority);
      return b.rating.compareTo(a.rating);
    });
    return list;
  }

  List<Restaurant> get visibleRestaurants {
    final category = repo.categories.firstWhereOrNull(
      (item) => item.id == activeCategory.value,
    );
    final search = query.toLowerCase();

    final results = repo.restaurants.where((restaurant) {
      if (category != null && category.id != 'all') {
        final matchesCuisine = restaurant.cuisines.any(
          (cuisine) => cuisine.toLowerCase() == category.label.toLowerCase(),
        );
        if (!matchesCuisine) return false;
      }

      if (openNowOnly.value && !restaurant.isOpen) return false;
      if (offersOnly.value && !restaurant.hasOffer) return false;
      if (restaurant.rating < minRating.value) return false;
      if (restaurant.priceTier > maxTier.value) return false;

      if (search.isNotEmpty) {
        final inRestaurant =
            '${restaurant.name} ${restaurant.cuisines.join(' ')} '
                    '${restaurant.offer ?? ''}'
                .toLowerCase()
                .contains(search);
        final inMenu = repo
            .menuFor(restaurant.id)
            .items
            .any(
              (item) =>
                  item.name.toLowerCase().contains(search) ||
                  item.description.toLowerCase().contains(search),
            );
        if (!inRestaurant && !inMenu) return false;
      }

      return true;
    }).toList();

    switch (sortBy.value) {
      case 'rating':
        results.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case 'eta':
        results.sort((a, b) => a.etaMin.compareTo(b.etaMin));
        break;
      case 'fee':
        results.sort((a, b) => a.deliveryFee.compareTo(b.deliveryFee));
        break;
      default:
        results.sort(_recommendedSort);
    }

    return results;
  }

  List<Dish> get visibleDishes {
    final search = query.toLowerCase();
    if (search.isEmpty) return repo.popularDishes;
    return repo.popularDishes
        .where(
          (dish) =>
              dish.name.toLowerCase().contains(search) ||
              dish.restaurant.toLowerCase().contains(search),
        )
        .toList(growable: false);
  }

  List<Restaurant> get recentRestaurants => appState.recent
      .map(repo.byId)
      .whereType<Restaurant>()
      .toList(growable: false);

  List<Restaurant> get favoriteRestaurants => appState.favorites
      .map(repo.byId)
      .whereType<Restaurant>()
      .toList(growable: false);

  bool isFavorite(Restaurant restaurant) => appState.isFavorite(restaurant.id);

  int get cartCount => cart.itemCount;

  void setSearch(String value) {
    appState.setSearchQuery(value);
  }

  void selectCategory(String categoryId) {
    activeCategory.value = activeCategory.value == categoryId
        ? 'all'
        : categoryId;
  }

  void toggleOpenNow() {
    openNowOnly.value = !openNowOnly.value;
  }

  void toggleOffers() {
    offersOnly.value = !offersOnly.value;
  }

  void setRating(double rating) {
    minRating.value = minRating.value == rating ? 0 : rating;
  }

  void setMaxTier(int tier) {
    maxTier.value = tier;
  }

  void setSort(String value) {
    if (sortOptions.containsKey(value)) sortBy.value = value;
  }

  void clearFilters() {
    activeCategory.value = 'all';
    openNowOnly.value = false;
    offersOnly.value = false;
    minRating.value = 0;
    maxTier.value = 3;
    sortBy.value = 'recommended';
    searchController.clear();
    appState.clearSearch();
  }

  void toggleFavorite(Restaurant restaurant) {
    final nowFavorite = appState.toggleFavorite(restaurant.id);
    final message = nowFavorite
        ? '${restaurant.name} saved to favorites'
        : '${restaurant.name} removed from favorites';
    if (nowFavorite) {
      AppFeedback.success(message);
    } else {
      AppFeedback.info(message);
    }
  }

  void openRestaurant(
    Restaurant restaurant, {
    String? heroTag,
    String? highlightItemId,
  }) {
    final args = <String, dynamic>{};
    if (heroTag != null) args['heroTag'] = heroTag;
    if (highlightItemId != null) args['highlightItemId'] = highlightItemId;
    Get.toNamed(
      AppRoutes.menuOf(restaurant.slug),
      arguments: args.isEmpty ? null : args,
    );
  }

  void openDish(Dish dish) {
    final restaurant = repo.bySlug(dish.restaurantSlug);
    if (restaurant != null) openRestaurant(restaurant);
  }

  void openAddressSheet() => AppSheets.show(const AddressSheet());

  void goToCart() {
    Get.find<ShellController>().changeTab(ShellController.cartTab);
  }

  void goToBrowse() {
    Get.find<ShellController>().changeTab(ShellController.browseTab);
  }

  Future<void> reload() async {
    await repo.load(force: true);
    if (repo.error.value == null) {
      AppFeedback.info('Menu is up to date');
    } else {
      AppFeedback.error('Still no connection. Please try again.');
    }
  }

  static int _recommendedSort(Restaurant a, Restaurant b) {
    if (a.priority != b.priority) return b.priority.compareTo(a.priority);
    if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
    if (a.verified != b.verified) return a.verified ? -1 : 1;
    final rating = b.rating.compareTo(a.rating);
    if (rating != 0) return rating;
    return a.deliveryFee.compareTo(b.deliveryFee);
  }
}
