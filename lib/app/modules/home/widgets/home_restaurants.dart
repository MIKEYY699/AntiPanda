import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/home_controller.dart';
import 'home_section.dart';
import 'restaurant_card.dart';

/// The first few restaurants, with one way to reach all of them.
class HomeRestaurants extends StatelessWidget {
  const HomeRestaurants({super.key, required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final restaurants = controller.homeRestaurants;
      final total = controller.totalCount;
      if (restaurants.isEmpty) return const SizedBox.shrink();
      return HomeSection(
        title: 'Restaurants',
        child: Column(
          children: [
            for (final restaurant in restaurants)
              RestaurantCard(
                restaurant: restaurant,
                onTap: () => controller.openRestaurant(restaurant),
              ),
            if (total > restaurants.length)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: controller.browseAll,
                    child: Text('See all $total restaurants'),
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }
}
