import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../shared/widgets/app_top_bar.dart';
import '../controllers/home_controller.dart';
import '../widgets/cuisine_row.dart';
import '../widgets/home_banner.dart';
import '../widgets/home_deals.dart';
import '../widgets/home_dishes.dart';
import '../widgets/home_restaurants.dart';
import '../widgets/home_search_button.dart';
import '../widgets/home_skeleton.dart';
import '../../../core/widgets/motion.dart';

/// The quickest way to start an order. Searching, filtering and the full list
/// of restaurants belong to Browse, so nothing here repeats them.
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<HomeController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Obx(() {
              final error = controller.loadError;
              if (!controller.isLoading && error == null) {
                return FadeSwap(
                  fill: true,
                  child: RevealScope(
                    key: const ValueKey('content'),
                    child: _HomeContent(controller: controller),
                  ),
                );
              }
              return FadeSwap(
                fill: true,
                child: Column(
                  key: ValueKey(error == null ? 'loading' : 'error'),
                  children: [
                    const AppTopBar(showAddress: true),
                    Expanded(
                      child: error == null
                          ? const HomeSkeleton()
                          : Center(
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
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: controller.reload,
      color: AppColors.primary,
      backgroundColor: AppColors.card,
      child: CustomScrollView(
        key: const PageStorageKey<String>('home-scroll'),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // The address slides away to make room, and returns on scrolling up.
          SliverAppBar(
            floating: true,
            snap: true,
            primary: false, // the SafeArea above handles the status bar
            automaticallyImplyLeading: false,
            backgroundColor: AppColors.background,
            toolbarHeight: AppTopBar.heightWithAddress(context),
            flexibleSpace: const AppTopBar(showAddress: true),
          ),
          // Search stays within reach while the rest scrolls.
          PinnedHeaderSliver(
            child: ColoredBox(
              color: AppColors.background,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                child: HomeSearchButton(onTap: controller.openSearch),
              ),
            ),
          ),
          SliverList.list(
            children: [
              const SizedBox(height: 10),
              Reveal(
                id: 0,
                index: 0,
                child: CuisineRow(controller: controller),
              ),
              Reveal(id: 1, index: 1, child: const HomeBanner()),
              Reveal(id: 2, index: 2, child: HomeDeals(controller: controller)),
              Reveal(
                id: 3,
                index: 3,
                child: HomeDishes(controller: controller),
              ),
              Reveal(
                id: 4,
                index: 4,
                child: HomeRestaurants(controller: controller),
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
