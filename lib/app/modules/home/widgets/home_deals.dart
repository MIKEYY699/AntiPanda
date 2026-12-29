import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_image.dart';
import '../controllers/home_controller.dart';
import 'home_section.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/app_card.dart';

/// Current offers from open restaurants, one per restaurant.
class HomeDeals extends StatelessWidget {
  const HomeDeals({super.key, required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final deals = controller.homeDeals;
      if (deals.isEmpty) return const SizedBox.shrink();
      return HomeSection(
        title: 'Deals',
        onSeeAll: controller.browseDeals,
        child: HomeRow(
          children: [for (final deal in deals) _DealCard(deal, controller)],
        ),
      );
    });
  }
}

class _DealCard extends StatelessWidget {
  const _DealCard(this.deal, this.controller);

  final HomeDeal deal;
  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    final details = [
      deal.restaurant.name,
      if (deal.expiresIn.isNotEmpty) deal.expiresIn,
    ];
    return PressScale(
      builder: (onHighlightChanged) => InkWell(
        onHighlightChanged: onHighlightChanged,
        onTap: () => controller.openRestaurant(deal.restaurant),
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 224,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CardShadow(
                radius: 14,
                child: AppImage(
                  url: deal.restaurant.image,
                  alt: deal.restaurant.alt,
                  width: 224,
                  height: 118,
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                deal.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.name,
              ),
              Text(
                details.join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.detail,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
