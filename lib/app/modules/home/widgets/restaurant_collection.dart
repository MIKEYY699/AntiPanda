import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../data/models/restaurant.dart';
import '../controllers/home_controller.dart';
import 'restaurant_card.dart';
import '../../../core/widgets/motion.dart';

/// The restaurant list in Browse: one column on phones, more on wide screens.
class RestaurantCollection extends StatelessWidget {
  const RestaurantCollection({
    super.key,
    required this.restaurants,
    required this.controller,
    required this.heroPrefix,
  });

  final List<Restaurant> restaurants;
  final HomeController controller;
  final String heroPrefix;

  @override
  Widget build(BuildContext context) {
    final empty = Padding(
      key: const ValueKey('empty'),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: EmptyState(
        icon: Icons.search_off_rounded,
        title: 'No restaurants found',
        message:
            'Try a different search or clear the filters to see every store.',
        actionLabel: 'Clear filters',
        onAction: controller.clearFilters,
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width < 660) {
          return LiveColumn(
            children: [
              if (restaurants.isEmpty) empty,
              for (final restaurant in restaurants)
                KeyedSubtree(
                  key: ValueKey(restaurant.id),
                  child: _card(restaurant),
                ),
            ],
          );
        }
        if (restaurants.isEmpty) return empty;
        return GridView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: restaurants.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: width >= 1020 ? 3 : 2,
            mainAxisExtent: RestaurantCard.gridHeight(context),
          ),
          itemBuilder: (context, index) => _card(restaurants[index]),
        );
      },
    );
  }

  Widget _card(Restaurant restaurant) {
    final heroTag = '$heroPrefix-${restaurant.id}';
    return Obx(
      () => RestaurantCard(
        restaurant: restaurant,
        showOffer: true,
        isFavorite: controller.isFavorite(restaurant),
        onFavorite: () => controller.toggleFavorite(restaurant),
        onTap: () => controller.openRestaurant(restaurant, heroTag: heroTag),
        heroTag: heroTag,
      ),
    );
  }
}
