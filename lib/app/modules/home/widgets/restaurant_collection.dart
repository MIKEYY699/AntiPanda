import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../data/models/restaurant.dart';
import '../controllers/home_controller.dart';
import 'restaurant_card.dart';

class RestaurantCollection extends StatelessWidget {
  const RestaurantCollection({
    super.key,
    required this.restaurants,
    required this.controller,
    required this.heroPrefix,
    this.emptyTitle = 'No restaurants found',
    this.emptyMessage =
        'Try a different search or clear the filters to see every store.',
  });

  final List<Restaurant> restaurants;
  final HomeController controller;
  final String heroPrefix;
  final String emptyTitle;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (restaurants.isEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: emptyTitle,
        message: emptyMessage,
        actionLabel: 'Clear filters',
        onAction: controller.clearFilters,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width < 660) {
          return Column(
            children: [
              for (var i = 0; i < restaurants.length; i++) ...[
                if (i != 0) const SizedBox(height: 11),
                Obx(() {
                  final restaurant = restaurants[i];
                  return RestaurantCard(
                    restaurant: restaurant,
                    isFavorite: controller.isFavorite(restaurant),
                    onFavorite: () => controller.toggleFavorite(restaurant),
                    onTap: () => controller.openRestaurant(
                      restaurant,
                      heroTag: '$heroPrefix-${restaurant.id}',
                    ),
                    horizontal: true,
                    heroTag: '$heroPrefix-${restaurant.id}',
                  );
                }),
              ],
            ],
          );
        }

        final columns = width >= 1020 ? 3 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: restaurants.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            mainAxisExtent: 304,
          ),
          itemBuilder: (context, index) {
            final restaurant = restaurants[index];
            return Obx(
              () => RestaurantCard(
                restaurant: restaurant,
                isFavorite: controller.isFavorite(restaurant),
                onFavorite: () => controller.toggleFavorite(restaurant),
                onTap: () => controller.openRestaurant(
                  restaurant,
                  heroTag: '$heroPrefix-${restaurant.id}',
                ),
                heroTag: '$heroPrefix-${restaurant.id}',
              ),
            );
          },
        );
      },
    );
  }
}

class RestaurantListSkeleton extends StatelessWidget {
  const RestaurantListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        3,
        (index) => const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: _SkeletonCard(),
        ),
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 166,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 124,
            decoration: const BoxDecoration(
              color: AppColors.muted,
              borderRadius: BorderRadius.horizontal(left: Radius.circular(20)),
            ),
          ),
          const Expanded(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Bar(width: 160, height: 15),
                  SizedBox(height: 8),
                  _Bar(width: 110, height: 11),
                  SizedBox(height: 14),
                  _Bar(width: 140, height: 11),
                  Spacer(),
                  _Bar(width: 90, height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.muted,
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }
}
