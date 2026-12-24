import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/choice_pill.dart';
import '../controllers/home_controller.dart';

class FilterBar extends StatelessWidget {
  const FilterBar({super.key, required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final sortLabel =
          HomeController.sortOptions[controller.sortBy.value] ?? 'Recommended';
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '${controller.visibleRestaurants.length} restaurants',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.foreground,
                  ),
                ),
                const Spacer(),
                if (controller.hasActiveFilters)
                  TextButton(
                    onPressed: controller.clearFilters,
                    child: const Text('Clear all'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoicePill(
                  label: 'Open now',
                  leading: const Icon(Icons.schedule_rounded),
                  selected: controller.openNowOnly.value,
                  onTap: controller.toggleOpenNow,
                ),
                ChoicePill(
                  label: 'Offers',
                  leading: const Icon(Icons.local_offer_rounded),
                  selected: controller.offersOnly.value,
                  onTap: controller.toggleOffers,
                ),
                PopupMenuButton<double>(
                  tooltip: 'Minimum rating',
                  onSelected: controller.setRating,
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 4.0, child: Text('4.0 and above')),
                    PopupMenuItem(value: 4.5, child: Text('4.5 and above')),
                    PopupMenuItem(value: 4.8, child: Text('4.8 and above')),
                  ],
                  child: ChoicePill(
                    label: controller.minRating.value == 0
                        ? 'Rating'
                        : '${controller.minRating.value}+ rating',
                    leading: const Icon(Icons.star_rounded),
                    selected: controller.minRating.value > 0,
                  ),
                ),
                PopupMenuButton<int>(
                  tooltip: 'Maximum price range',
                  onSelected: controller.setMaxTier,
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 1, child: Text('Up to Rs')),
                    PopupMenuItem(value: 2, child: Text('Up to Rs Rs')),
                    PopupMenuItem(value: 3, child: Text('Up to Rs Rs Rs')),
                  ],
                  child: ChoicePill(
                    label: controller.maxTier.value == 3
                        ? 'Price'
                        : 'Up to ${List.filled(controller.maxTier.value, 'Rs').join(' ')}',
                    leading: const Icon(Icons.payments_outlined),
                    selected: controller.maxTier.value != 3,
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Sort restaurants',
                  onSelected: controller.setSort,
                  itemBuilder: (context) => HomeController.sortOptions.entries
                      .map(
                        (entry) => PopupMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                      )
                      .toList(),
                  child: ChoicePill(
                    label: sortLabel,
                    leading: const Icon(Icons.swap_vert_rounded),
                    selected: controller.sortBy.value != 'recommended',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
          ],
        ),
      );
    });
  }
}
