import 'package:flutter/material.dart' hide MenuController;
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../data/models/restaurant.dart';
import '../../../shared/widgets/app_footer.dart';
import '../../../shared/widgets/app_top_bar.dart';
import '../controllers/menu_controller.dart';
import '../widgets/menu_browser.dart';
import '../widgets/menu_cart_bar.dart';
import '../widgets/restaurant_info_card.dart';

class MenuView extends StatelessWidget {
  const MenuView({super.key});

  static const _maxWidth = 860.0;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MenuController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Obx(() {
        if (controller.isLoading) return _loading(controller);

        final restaurant = controller.restaurant.value;
        if (restaurant == null || controller.menu.value == null) {
          return _notFound(controller);
        }

        return CustomScrollView(
          key: PageStorageKey<String>('menu-${restaurant.id}'),
          physics: const BouncingScrollPhysics(),
          slivers: [
            _appBar(controller, restaurant),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxWidth),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: RestaurantInfoCard(restaurant: restaurant),
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 18)),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxWidth),
                  child: MenuBrowser(controller: controller),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxWidth),
                  child: const AppFooter(),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        );
      }),
      bottomNavigationBar: MenuCartBar(controller: controller),
    );
  }

  Widget _loading(MenuController controller) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          AppTopBar(
            title: 'Menu',
            showBrand: false,
            showAddress: false,
            showNotifications: false,
            showCart: false,
            onBack: controller.goBack,
          ),
          const Expanded(child: Center(child: CircularProgressIndicator())),
        ],
      ),
    );
  }

  Widget _notFound(MenuController controller) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          AppTopBar(
            title: 'Menu',
            showBrand: false,
            showAddress: false,
            showNotifications: false,
            showCart: false,
            onBack: controller.goBack,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: EmptyState(
                    icon: Icons.storefront_outlined,
                    title: 'This menu is not available',
                    message:
                        'The demo catalogue could not find this restaurant. '
                        'Head back and pick another store from the list.',
                    actionLabel: 'Back to restaurants',
                    onAction: controller.goBack,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _appBar(MenuController controller, Restaurant restaurant) {
    return SliverAppBar(
      expandedHeight: 250,
      pinned: true,
      stretch: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      leadingWidth: 62,
      leading: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: Center(
          child: _RoundAction(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Back',
            onTap: controller.goBack,
          ),
        ),
      ),
      actions: [
        Obx(
          () => _RoundAction(
            icon: controller.isFavorite
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            iconColor:
                controller.isFavorite ? AppColors.primary : AppColors.foreground,
            tooltip: controller.isFavorite
                ? 'Remove from favorites'
                : 'Save to favorites',
            onTap: controller.toggleFavorite,
          ),
        ),
        const SizedBox(width: 8),
        Obx(() {
          final count = controller.cart.itemCount;
          return _RoundAction(
            icon: Icons.shopping_bag_outlined,
            tooltip: 'Open cart',
            badge: count,
            onTap: controller.goToCart,
          );
        }),
        const SizedBox(width: 12),
      ],
      flexibleSpace: FlexibleSpaceBar(
        stretchModes: const [StretchMode.zoomBackground],
        background: Stack(
          fit: StackFit.expand,
          children: [
            Hero(
              tag: controller.heroTag ?? 'menu-${restaurant.id}',
              child: AppImage(
                url: restaurant.image,
                alt: restaurant.alt,
                fit: BoxFit.cover,
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.18),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.68),
                  ],
                  stops: const [0, 0.42, 1],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 14,
              child: Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: StatusPill(
                        label: restaurant.statusLabel,
                        tone: restaurant.isBusy
                            ? StatusTone.warning
                            : restaurant.isOpen
                                ? StatusTone.success
                                : StatusTone.danger,
                        showDot: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      restaurant.priceLevel,
                      style: const TextStyle(
                        fontSize: 10.5,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                        color: AppColors.foreground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.iconColor = AppColors.foreground,
    this.badge = 0,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color iconColor;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.95),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Icon(icon, size: 19, color: iconColor),
                if (badge > 0)
                  Positioned(
                    top: -3,
                    right: -3,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        badge > 9 ? '9+' : '$badge',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 8.5,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
