import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_search_field.dart';
import '../../../core/widgets/status_pill.dart';
import '../controllers/home_controller.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            greeting().toUpperCase(),
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Order from the best\nrestaurants near you',
            maxLines: 2,
            style: TextStyle(
              fontSize: 30,
              height: 1.15,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              color: AppColors.foreground,
            ),
          ),
          const SizedBox(height: 10),
          Obx(() {
            final address = controller.address;
            return InkWell(
              onTap: controller.openAddressSheet,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      size: 15,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        address == null
                            ? 'Add a delivery address'
                            : '${address.label} · ${address.shortArea}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.3,
                          fontWeight: FontWeight.w700,
                          color: AppColors.foreground,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: AppColors.mutedForeground,
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 14),
          AppSearchField(
            controller: controller.searchController,
            hint: 'Search restaurants, dishes or deals',
            onChanged: controller.setSearch,
          ),
          const SizedBox(height: 12),
          Obx(
            () => Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                StatusPill(
                  label:
                      '${controller.acceptingCount} of ${controller.totalCount} open now',
                  tone: StatusTone.success,
                  showDot: true,
                ),
                StatusPill(
                  label: '${controller.liveOfferCount} live offers',
                  tone: StatusTone.primary,
                  icon: Icons.local_offer_rounded,
                ),
                StatusPill(
                  label: 'Avg ${controller.averageEta} min',
                  tone: StatusTone.accent,
                  icon: Icons.schedule_rounded,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
