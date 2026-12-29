import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_image.dart';
import '../../../data/models/menu_content.dart';
import '../controllers/home_controller.dart';
import 'home_section.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/app_card.dart';

/// Dishes that restaurant owners marked as popular.
class HomeDishes extends StatelessWidget {
  const HomeDishes({super.key, required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final dishes = controller.homeDishes;
      if (dishes.isEmpty) return const SizedBox.shrink();
      return HomeSection(
        title: 'Popular dishes',
        child: HomeRow(
          children: [for (final dish in dishes) _DishCard(dish, controller)],
        ),
      );
    });
  }
}

class _DishCard extends StatelessWidget {
  const _DishCard(this.dish, this.controller);

  final Dish dish;
  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      builder: (onHighlightChanged) => InkWell(
        onHighlightChanged: onHighlightChanged,
        onTap: () => controller.openDish(dish),
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 132,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CardShadow(
                radius: 14,
                child: AppImage(
                  url: dish.image,
                  alt: dish.alt,
                  width: 132,
                  height: 108,
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                dish.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.name,
              ),
              Text(
                dish.restaurant,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.detail,
              ),
              const SizedBox(height: 2),
              Text.rich(
                TextSpan(
                  text: money(dish.effectivePrice),
                  children: [
                    if (dish.hasPromo) ...[
                      const TextSpan(text: '  '),
                      TextSpan(
                        text: money(dish.price),
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: AppColors.mutedForeground,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.name.copyWith(fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
