import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/choice_pill.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../../data/models/restaurant.dart';
import '../controllers/home_controller.dart';

class RecentFavorites extends StatefulWidget {
  const RecentFavorites({super.key, required this.controller});

  final HomeController controller;

  @override
  State<RecentFavorites> createState() => _RecentFavoritesState();
}

class _RecentFavoritesState extends State<RecentFavorites> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return Obx(() {
      final favorites = controller.favoriteRestaurants;
      final recent = controller.recentRestaurants;
      final list = _tab == 0 ? favorites : recent;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SectionHeader(
              title: 'Your corner',
              subtitle: 'Saved favourites and stores you recently opened',
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              children: [
                ChoicePill(
                  label: 'Favorites',
                  trailing: Text('${favorites.length}'),
                  leading: const Icon(Icons.favorite_rounded),
                  selected: _tab == 0,
                  onTap: () => setState(() => _tab = 0),
                ),
                ChoicePill(
                  label: 'Recently viewed',
                  trailing: Text('${recent.length}'),
                  leading: const Icon(Icons.history_rounded),
                  selected: _tab == 1,
                  onTap: () => setState(() => _tab = 1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: list.isEmpty
                ? EmptyState(
                    compact: true,
                    icon: _tab == 0
                        ? Icons.favorite_border_rounded
                        : Icons.history_rounded,
                    title: _tab == 0
                        ? 'No favorites yet'
                        : 'Nothing viewed yet',
                    message: _tab == 0
                        ? 'Tap the heart on any restaurant to keep it here.'
                        : 'Open a restaurant menu and it will appear here for a quick return.',
                    actionLabel: 'Browse restaurants',
                    onAction: controller.goToBrowse,
                  )
                : SizedBox(
                    height: 94,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        final restaurant = list[index];
                        return _CompactRestaurantCard(
                          restaurant: restaurant,
                          favorite: _tab == 0,
                          onTap: () =>
                              controller.openRestaurant(restaurant),
                        );
                      },
                    ),
                  ),
          ),
        ],
      );
    });
  }
}

class _CompactRestaurantCard extends StatelessWidget {
  const _CompactRestaurantCard({
    required this.restaurant,
    required this.favorite,
    required this.onTap,
  });

  final Restaurant restaurant;
  final bool favorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 258,
      child: AppCard(
        padding: const EdgeInsets.all(10),
        onTap: onTap,
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: AppImage(
                url: restaurant.image,
                alt: restaurant.alt,
                width: 64,
                height: 64,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          restaurant.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (favorite)
                        const Icon(
                          Icons.favorite_rounded,
                          size: 13,
                          color: AppColors.primary,
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    restaurant.cuisinesText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 12,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        restaurant.ratingLabel,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.schedule_rounded,
                        size: 11,
                        color: AppColors.mutedForeground,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        restaurant.eta,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        money(restaurant.deliveryFee),
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                    ],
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
