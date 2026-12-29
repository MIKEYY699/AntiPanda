import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_image.dart';
import '../../../data/models/restaurant.dart';
import '../../../services/order_service.dart';
import '../controllers/home_controller.dart';
import 'home_section.dart';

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
              _RestaurantRow(
                restaurant,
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

class _RestaurantRow extends StatelessWidget {
  const _RestaurantRow(this.restaurant, {required this.onTap});

  final Restaurant restaurant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final rating =
        Get.find<OrderService>().effectiveRating(
          restaurant.slug,
          restaurant.rating,
        ) ??
        restaurant.rating;
    // Say something about opening only when it affects ordering.
    final notice = restaurant.isClosed || restaurant.isBusy
        ? restaurant.statusLabel
        : null;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Opacity(
              opacity: restaurant.isClosed ? 0.5 : 1,
              child: AppImage(
                url: restaurant.image,
                alt: restaurant.alt,
                width: 76,
                height: 76,
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          restaurant.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: HomeText.name,
                        ),
                      ),
                      if (rating > 0) ...[
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: AppColors.warning,
                          semanticLabel: 'Rating',
                        ),
                        const SizedBox(width: 2),
                        Text(
                          ratingText(rating),
                          style: HomeText.name.copyWith(fontSize: 13),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    restaurant.cuisines.take(2).join(', '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: HomeText.detail,
                  ),
                  Text(
                    notice ?? '${restaurant.eta} · ${restaurant.feeLabel}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: notice == null
                        ? HomeText.detail
                        : HomeText.detail.copyWith(
                            color: AppColors.warning,
                            fontWeight: FontWeight.w700,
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
