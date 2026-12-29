import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/choice_pill.dart';
import '../controllers/home_controller.dart';

/// Sorting and filters for Browse, in one row that slides sideways.
class FilterBar extends StatelessWidget {
  const FilterBar({super.key, required this.controller});

  final HomeController controller;

  static final _ratings = <double, String>{
    0: 'Any rating',
    4.0: '4.0 and above',
    4.5: '4.5 and above',
    4.8: '4.8 and above',
  };

  static const _prices = <int, String>{
    3: 'Any price',
    2: 'Low to medium',
    1: 'Low prices',
  };

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final sort = controller.sortBy.value;
      final rating = controller.minRating.value;
      final tier = controller.maxTier.value;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          spacing: 8,
          children: [
            _MenuPill<String>(
              tooltip: 'Sort restaurants',
              label: sort == 'recommended'
                  ? 'Sort'
                  : HomeController.sortOptions[sort]!,
              active: sort != 'recommended',
              options: HomeController.sortOptions,
              value: sort,
              onSelected: controller.setSort,
            ),
            ChoicePill(
              label: 'Open now',
              selected: controller.openNowOnly.value,
              onTap: controller.toggleOpenNow,
            ),
            ChoicePill(
              label: 'Offers',
              selected: controller.offersOnly.value,
              onTap: controller.toggleOffers,
            ),
            _MenuPill<double>(
              tooltip: 'Minimum rating',
              label: rating == 0 ? 'Rating' : 'Rated $rating+',
              active: rating > 0,
              options: _ratings,
              value: rating,
              onSelected: controller.setRating,
            ),
            _MenuPill<int>(
              tooltip: 'Price range',
              label: tier == 3 ? 'Price' : _prices[tier]!,
              active: tier != 3,
              options: _prices,
              value: tier,
              onSelected: controller.setMaxTier,
            ),
          ],
        ),
      );
    });
  }
}

class _MenuPill<T> extends StatelessWidget {
  const _MenuPill({
    required this.tooltip,
    required this.label,
    required this.active,
    required this.options,
    required this.value,
    required this.onSelected,
  });

  final String tooltip;
  final String label;
  final bool active;
  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      tooltip: tooltip,
      initialValue: value,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final option in options.entries)
          PopupMenuItem(value: option.key, child: Text(option.value)),
      ],
      child: ChoicePill(
        label: label,
        selected: active,
        trailing: Icon(
          Icons.keyboard_arrow_down_rounded,
          size: 15,
          color: active ? Colors.white : AppColors.mutedForeground,
        ),
      ),
    );
  }
}
