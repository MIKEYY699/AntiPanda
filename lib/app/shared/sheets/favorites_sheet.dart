import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/app_sheet_scaffold.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/models/restaurant.dart';
import '../../data/repositories/demo_repository.dart';
import '../../routes/app_routes.dart';
import '../../services/app_state_service.dart';
import '../../core/widgets/app_card.dart';

class FavoritesSheet extends StatelessWidget {
  const FavoritesSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = Get.find<AppStateService>();
    final repo = Get.find<DemoRepository>();

    return AppSheetScaffold(
      title: 'Favourites',
      onClose: Get.back,
      headerPadding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
      bodyPadding: EdgeInsets.zero,
      maxHeightFactor: 0.72,
      body: Obx(() {
        final favorites = appState.favorites
            .map(repo.byId)
            .whereType<Restaurant>()
            .toList();

        final recent = appState.recent
            .where((id) => !appState.favorites.contains(id))
            .map(repo.byId)
            .whereType<Restaurant>()
            .toList();
        // A piece of text is a heading or note between the restaurants.
        final rows = <Object>[
          if (favorites.isEmpty)
            'Tap the heart on a restaurant to save it here.',
          ...favorites,
          if (recent.isNotEmpty) ...['Recently viewed', ...recent],
        ];

        if (favorites.isEmpty && recent.isEmpty) {
          return const Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 28),
            child: EmptyState(
              icon: Icons.favorite_border_rounded,
              title: 'No favourites yet',
              message: 'Tap the heart on a restaurant to save it here.',
            ),
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
          itemCount: rows.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final row = rows[index];
            if (row is! Restaurant) {
              final heading = row == 'Recently viewed';
              return Padding(
                padding: EdgeInsets.fromLTRB(4, heading ? 12 : 0, 4, 0),
                child: Text(
                  '$row',
                  style: heading
                      ? Theme.of(context).textTheme.titleMedium
                      : Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: AppColors.mutedForeground),
                ),
              );
            }
            final restaurant = row;
            return CardShadow(
              radius: 18,
              child: Material(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  onTap: () {
                    appState.recordViewed(restaurant.id);
                    Get.back();
                    Get.toNamed(AppRoutes.menuOf(restaurant.slug));
                  },
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 64,
                            height: 64,
                            child: AppImage(
                              url: restaurant.image,
                              alt: restaurant.alt,
                              width: 64,
                              height: 64,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                restaurant.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.foreground,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                restaurant.cuisinesText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.mutedForeground,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Icon(
                                    Icons.star_rounded,
                                    size: 14,
                                    color: AppColors.warning,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    restaurant.ratingLabel,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.foreground,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    restaurant.eta,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.mutedForeground,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    money(restaurant.deliveryFee),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.mutedForeground,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.mutedForeground,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      }),
    );
  }
}
