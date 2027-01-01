import 'dart:math' as math;

import 'package:flutter/material.dart' hide MenuController;
import 'package:get/get.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/count_badge.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../data/models/restaurant.dart';
import '../../../data/models/menu_content.dart';
import '../../../shared/widgets/app_footer.dart';
import '../../../shared/widgets/app_top_bar.dart';
import '../controllers/menu_controller.dart';
import '../widgets/menu_browser.dart';
import '../widgets/menu_cart_bar.dart';
import '../widgets/menu_cart_sidebar.dart';
import '../widgets/restaurant_info_card.dart';
import '../../../core/widgets/motion.dart';

class MenuView extends StatelessWidget {
  const MenuView({super.key});

  static const _maxWidth = 860.0;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MenuController>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final showSidebar = constraints.maxWidth >= 1180;
        return Scaffold(
          backgroundColor: AppColors.background,
          body: Row(
            children: [
              Expanded(
                child: Obx(() {
                  if (controller.isLoading) return _loading(controller);

                  final restaurant = controller.restaurant.value;
                  controller.isFavorite;
                  controller.cart.itemCount;
                  controller.selectedCategory.value;
                  controller.searchQuery.value;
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
                            constraints: const BoxConstraints(
                              maxWidth: _maxWidth,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                              child: Reveal(
                                child: RestaurantInfoCard(
                                  restaurant: restaurant,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (controller.offers.isNotEmpty) ...[
                        const SliverToBoxAdapter(child: SizedBox(height: 14)),
                        SliverToBoxAdapter(
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxWidth: _maxWidth,
                              ),
                              child: Reveal(
                                index: 1,
                                child: _OffersStrip(offers: controller.offers),
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SliverToBoxAdapter(child: SizedBox(height: 18)),
                      SliverLayoutBuilder(
                        builder: (context, constraints) => SliverPadding(
                          padding: EdgeInsets.symmetric(
                            horizontal: math.max(
                              0,
                              (constraints.crossAxisExtent - _maxWidth) / 2,
                            ),
                          ),
                          sliver: MenuBrowser(controller: controller),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: _maxWidth,
                            ),
                            child: const AppFooter(),
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 24)),
                    ],
                  );
                }),
              ),
              if (showSidebar) ...[
                const SizedBox(width: 16),
                SizedBox(
                  width: 340,
                  child: SafeArea(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(0, 20, 20, 20),
                      child: MenuCartSidebar(controller: controller),
                    ),
                  ),
                ),
              ],
            ],
          ),
          bottomNavigationBar: showSidebar
              ? null
              : MenuCartBar(controller: controller),
        );
      },
    );
  }

  Widget _loading(MenuController controller) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          AppTopBar(
            title: 'Menu',
            showNotifications: false,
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
            showNotifications: false,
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
                        'We could not find this restaurant. It may be closed or no longer listed. '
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
        _RoundAction(
          icon: controller.isFavorite
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          iconColor: controller.isFavorite
              ? AppColors.primary
              : AppColors.foreground,
          tooltip: controller.isFavorite
              ? 'Remove from favorites'
              : 'Save to favorites',
          onTap: controller.toggleFavorite,
        ),
        const SizedBox(width: 8),
        _RoundAction(
          icon: Icons.shopping_bag_outlined,
          tooltip: 'Open cart',
          badge: controller.cart.itemCount,
          onTap: controller.goToCart,
        ),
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
                previewSize: 92, // the photo on the Browse card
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.card.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      restaurant.priceLevel,
                      style: TextStyle(
                        fontSize: 11,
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

class _OffersStrip extends StatelessWidget {
  const _OffersStrip({required this.offers});

  final List<Offer> offers;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'Offers from this restaurant',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.foreground,
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 184,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: offers.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final offer = offers[index];
              return Container(
                width: 270,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.18),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: AppColors.primaryFill,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.local_offer_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                        const Spacer(),
                        if (offer.expiresIn.trim().isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.card,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              offer.expiresIn,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppColors.mutedForeground,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      offer.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.foreground,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      offer.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                        color: AppColors.mutedForeground,
                      ),
                    ),
                    const Spacer(),
                    if (offer.code != null && offer.code!.trim().isNotEmpty)
                      OutlinedButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: offer.code!),
                          );
                          AppFeedback.success('Copied ${offer.code}');
                        },
                        icon: const Icon(Icons.copy_rounded, size: 14),
                        label: Text(
                          offer.code!,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 32),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          side: BorderSide(color: AppColors.primary),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.iconColor,
    this.badge = 0,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? iconColor;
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
              color: AppColors.card.withValues(alpha: 0.95),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Pop(
                  child: Icon(
                    icon,
                    key: ValueKey(icon),
                    size: 19,
                    color: iconColor ?? AppColors.foreground,
                  ),
                ),
                Positioned(
                  top: -3,
                  right: -3,
                  child: Pop(
                    child: badge == 0
                        ? const SizedBox.shrink()
                        : CountBadge(badge, minSize: 16),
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
