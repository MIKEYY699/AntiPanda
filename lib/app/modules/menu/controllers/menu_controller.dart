import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_dialogs.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../data/models/cart_models.dart';
import '../../../data/models/menu_content.dart';
import '../../../data/models/menu_models.dart';
import '../../../data/models/restaurant.dart';
import '../../../data/repositories/demo_repository.dart';
import '../../../services/app_state_service.dart';
import '../../../services/cart_service.dart';
import '../../shell/controllers/shell_controller.dart';
import '../../cart/controllers/checkout_controller.dart';
import '../widgets/customize_sheet.dart';

class MenuController extends GetxController {
  final DemoRepository repo = Get.find<DemoRepository>();
  final AppStateService appState = Get.find<AppStateService>();
  final CartService cart = Get.find<CartService>();

  final Rxn<Restaurant> restaurant = Rxn<Restaurant>();
  final Rxn<RestaurantMenu> menu = Rxn<RestaurantMenu>();
  final selectedCategory = 'all'.obs;
  final searchQuery = ''.obs;
  final vegetarianOnly = false.obs;
  final searchController = TextEditingController();

  String? _slug;
  String? _highlightItemId;
  String? heroTag;
  Worker? _catalogWorker;

  @override
  void onInit() {
    super.onInit();
    _slug = Get.parameters['slug'];
    final args = Get.arguments;
    if (args is Map && args['highlightItemId'] is String) {
      _highlightItemId = args['highlightItemId'] as String;
    }
    if (args is Map && args['heroTag'] is String) {
      heroTag = args['heroTag'] as String;
    }
  }

  @override
  void onReady() {
    super.onReady();
    if (repo.ready.value) {
      _setup();
    } else {
      ever(repo.ready, (isReady) {
        if (isReady == true) _setup();
      });
    }
    _catalogWorker = ever(repo.revision, (_) {
      if (repo.ready.value) _setup();
    });
  }

  @override
  void onClose() {
    _catalogWorker?.dispose();
    searchController.dispose();
    super.onClose();
  }

  void _setup() {
    final venue = repo.bySlug(_slug);
    restaurant.value = venue;
    if (venue == null) return;

    menu.value = repo.menuFor(venue.id);
    if (!hasVegetarianItems) vegetarianOnly.value = false;
    appState.recordViewed(venue.id);

    final highlight = _highlightItemId;
    if (highlight != null) {
      final item = menu.value!.items.firstWhereOrNull(
        (entry) => entry.id == highlight,
      );
      if (item != null) selectedCategory.value = item.categoryId;
    }
  }

  bool get isLoading => !repo.ready.value;
  bool get notFound =>
      repo.ready.value && (restaurant.value == null || menu.value == null);
  bool get isOrderingOpen => restaurant.value?.isOpen ?? false;
  bool get isFavorite {
    final venue = restaurant.value;
    return venue != null && appState.isFavorite(venue.id);
  }

  List<MenuCategory> get categories => menu.value?.categories ?? const [];
  List<MenuItemModel> get allItems => menu.value?.items ?? const [];

  /// Without the codes this customer has already used.
  List<Offer> get offers {
    final all = menu.value?.offers ?? const <Offer>[];
    if (!Get.isRegistered<CheckoutController>()) return all;
    final checkout = Get.find<CheckoutController>();
    return all.where((offer) => !checkout.isUsedUp(offer.code)).toList();
  }

  String get searchHint => menu.value?.searchHint ?? 'Search the menu…';

  String get selectedCategoryLabel => selectedCategory.value == 'all'
      ? 'The full menu'
      : categories
                .firstWhereOrNull((item) => item.id == selectedCategory.value)
                ?.label ??
            'Menu';

  String get activeQuery => searchQuery.value.trim();

  List<MenuItemModel> get visibleItems {
    final category = selectedCategory.value;
    final query = activeQuery.toLowerCase();
    final items = allItems.where((item) {
      if (category != 'all' && item.categoryId != category) return false;
      if (vegetarianOnly.value && !item.isVegetarian) {
        return false;
      }
      if (query.isNotEmpty &&
          !item.name.toLowerCase().contains(query) &&
          !item.description.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList();

    items.sort((a, b) {
      if (a.isOut != b.isOut) return a.isOut ? 1 : -1;
      return 0;
    });
    return items;
  }

  List<MenuItemModel> itemsForCategory(String categoryId) {
    return allItems
        .where((item) => item.categoryId == categoryId)
        .toList(growable: false);
  }

  /// The filter is only useful when this menu marks its vegetarian dishes.
  bool get hasVegetarianItems => allItems.any((item) => item.isVegetarian);

  bool get hasVisibleItems => visibleItems.isNotEmpty;

  int get cartCount =>
      cart.restaurant.value?.id == restaurant.value?.id ? cart.itemCount : 0;

  int get cartSubtotal =>
      cart.restaurant.value?.id == restaurant.value?.id ? cart.subtotal : 0;

  int quantityForItem(String itemId) =>
      cart.restaurant.value?.id == restaurant.value?.id
      ? cart.quantityForItem(itemId)
      : 0;

  void selectCategory(String categoryId) {
    selectedCategory.value = categoryId;
  }

  void setSearch(String value) {
    searchQuery.value = value;
  }

  void clearSearch() {
    searchController.clear();
    searchQuery.value = '';
    vegetarianOnly.value = false;
  }

  void toggleVegetarianOnly() {
    vegetarianOnly.value = !vegetarianOnly.value;
  }

  void toggleFavorite() {
    final venue = restaurant.value;
    if (venue == null) return;
    final nowFavorite = appState.toggleFavorite(venue.id);
    final message = nowFavorite
        ? '${venue.name} saved to favorites'
        : 'Removed from favorites';
    if (nowFavorite) {
      AppFeedback.success(message);
    } else {
      AppFeedback.info(message);
    }
  }

  Future<void> openItem(BuildContext context, MenuItemModel item) async {
    final venue = restaurant.value;
    if (venue != null && !venue.isOpen) {
      final opens = venue.opensAt;
      AppFeedback.error(
        opens == null || opens.trim().isEmpty
            ? '${venue.name} is closed right now.'
            : '${venue.name} is closed right now. It opens at $opens.',
      );
      return;
    }
    if (item.isOut) {
      AppFeedback.error('${item.name} is sold out right now');
      return;
    }

    if (!item.hasModifiers) {
      _addToCart(item, const CustomizeResult());
      return;
    }

    final result = await showModalBottomSheet<CustomizeResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (_) => CustomizeSheet(item: item),
    );
    if (result != null) _addToCart(item, result);
  }

  void _addToCart(MenuItemModel item, CustomizeResult result) {
    final venue = restaurant.value;
    if (venue == null) return;

    final line = CartLine(
      lineId: 'line-${DateTime.now().microsecondsSinceEpoch}',
      itemId: item.id,
      name: item.name,
      image: item.image,
      alt: item.alt,
      basePrice: item.effectivePrice,
      modifiers: result.modifiers,
      quantity: result.quantity,
      instructions: result.instructions,
      stockLimit: item.isLow ? item.stockLeft : null,
    );

    final outcome = cart.addLine(venue, line);
    switch (outcome) {
      case CartAddOutcome.added:
      case CartAddOutcome.merged:
        AppFeedback.addedToCart(item.name);
        break;
      case CartAddOutcome.limitReached:
        AppFeedback.info(
          'You already have the most ${item.name} you can order at once.',
        );
        break;
      case CartAddOutcome.conflict:
        AppDialogs.confirm(
          title: 'Start a new cart?',
          message:
              'Your cart already has items from ${cart.restaurant.value?.name ?? 'another restaurant'}. '
              'Replace them with items from ${venue.name}?',
          cancelLabel: 'Keep current cart',
          confirmLabel: 'Replace cart',
          buttonColor: AppColors.primaryFill,
          onConfirm: () {
            cart.startNewCart(venue, line);
            if (Get.isRegistered<CheckoutController>()) {
              Get.find<CheckoutController>().removeCoupon();
            }
            AppFeedback.addedToCart(item.name);
          },
        );
        break;
    }
  }

  void goToCart() {
    Get.until((route) => route.isFirst);
    Get.find<ShellController>().changeTab(ShellController.cartTab);
  }

  /// Not Get.back(): while a message is showing, that only closes the message.
  void goBack() => Get.key.currentState?.maybePop();
}
