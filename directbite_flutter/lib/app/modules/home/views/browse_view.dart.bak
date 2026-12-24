import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_search_field.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../shared/widgets/app_footer.dart';
import '../../../shared/widgets/app_top_bar.dart';
import '../controllers/home_controller.dart';
import '../widgets/category_strip.dart';
import '../widgets/filter_bar.dart';
import '../widgets/restaurant_collection.dart';

class BrowseView extends StatelessWidget {
  const BrowseView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<HomeController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: const AppTopBar(),
              ),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1180),
                  child: Obx(() {
                    if (controller.isLoading) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final error = controller.loadError;
                    if (error != null) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: EmptyState(
                            icon: Icons.cloud_off_rounded,
                            title: 'The menu did not load',
                            message: error,
                            actionLabel: 'Try again',
                            onAction: controller.reload,
                          ),
                        ),
                      );
                    }

                    return CustomScrollView(
                      key: const PageStorageKey<String>('browse-scroll'),
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(child: _header(context, controller)),
                        const SliverToBoxAdapter(child: SizedBox(height: 18)),
                        SliverToBoxAdapter(
                          child: CategoryStrip(
                            controller: controller,
                            showHeader: false,
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 16)),
                        SliverToBoxAdapter(
                          child: FilterBar(controller: controller),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 2)),
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          sliver: SliverToBoxAdapter(
                            child: Obx(
                              () => RestaurantCollection(
                                restaurants: controller.visibleRestaurants,
                                controller: controller,
                                heroPrefix: 'browse',
                              ),
                            ),
                          ),
                        ),
                        const SliverToBoxAdapter(child: AppFooter()),
                        const SliverToBoxAdapter(child: SizedBox(height: 24)),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context, HomeController controller) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'THE FULL MENU',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Find your next meal',
            style: TextStyle(
              fontSize: 30,
              height: 1.13,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.9,
              color: AppColors.foreground,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '${controller.totalCount} stores across the sample catalogue. '
            'Search by restaurant, cuisine or dish.',
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.45,
              fontWeight: FontWeight.w600,
              color: AppColors.mutedForeground,
            ),
          ),
          const SizedBox(height: 14),
          AppSearchField(
            controller: controller.searchController,
            hint: 'Search restaurants, dishes or deals',
            onChanged: controller.setSearch,
          ),
        ],
      ),
    );
  }
}
