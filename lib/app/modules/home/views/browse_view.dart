import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_search_field.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../shared/widgets/app_top_bar.dart';
import '../controllers/home_controller.dart';
import '../widgets/category_strip.dart';
import '../widgets/filter_bar.dart';
import '../widgets/restaurant_collection.dart';
import '../../../core/widgets/motion.dart';

/// Every restaurant, with search and filters.
class BrowseView extends StatelessWidget {
  const BrowseView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<HomeController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Column(
              children: [
                const AppTopBar(title: 'Browse', showNotifications: false),
                Expanded(
                  child: Obx(() {
                    if (controller.isLoading) {
                      return const FadeSwap(
                        fill: true,
                        child: Center(
                          key: ValueKey('loading'),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }
                    final error = controller.loadError;
                    if (error != null) {
                      return FadeSwap(
                        fill: true,
                        child: Center(
                          key: const ValueKey('error'),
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
                        ),
                      );
                    }
                    return FadeSwap(
                      fill: true,
                      child: _BrowseContent(
                        key: const ValueKey('content'),
                        controller: controller,
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BrowseContent extends StatelessWidget {
  const _BrowseContent({super.key, required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: controller.reload,
      color: AppColors.primary,
      backgroundColor: AppColors.card,
      child: CustomScrollView(
        key: const PageStorageKey<String>('browse-scroll'),
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          PinnedHeaderSliver(
            child: ColoredBox(
              color: AppColors.background,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                child: AppSearchField(
                  controller: controller.searchController,
                  focusNode: controller.searchFocus,
                  hint: 'Search restaurants or dishes',
                  onChanged: controller.setSearch,
                ),
              ),
            ),
          ),
          SliverList.list(
            children: [
              const SizedBox(height: 6),
              CategoryStrip(controller: controller),
              const SizedBox(height: 10),
              FilterBar(controller: controller),
              _ResultCount(controller: controller),
              Obx(
                () => RestaurantCollection(
                  restaurants: controller.visibleRestaurants,
                  controller: controller,
                  heroPrefix: 'browse',
                ),
              ),
              // Room for the floating navigation bar.
              SizedBox(height: MediaQuery.paddingOf(context).bottom + 24),
            ],
          ),
        ],
      ),
    );
  }
}

class _ResultCount extends StatelessWidget {
  const _ResultCount({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 6, top: 6),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Obx(
          () => Row(
            children: [
              Expanded(
                child: LiveText(
                  plural(controller.visibleRestaurants.length, 'restaurant'),
                  style: AppText.detail,
                ),
              ),
              if (controller.hasActiveFilters)
                TextButton(
                  onPressed: controller.clearFilters,
                  child: const Text('Clear filters'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
