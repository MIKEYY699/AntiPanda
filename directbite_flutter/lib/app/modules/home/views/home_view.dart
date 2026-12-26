import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../../shared/widgets/app_footer.dart';
import '../../../shared/widgets/app_top_bar.dart';
import '../controllers/home_controller.dart';
import '../widgets/category_strip.dart';
import '../widgets/deals_section.dart';
import '../widgets/home_header.dart';
import '../widgets/home_skeleton.dart';
import '../widgets/restaurant_collection.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<HomeController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Obx(() {
          if (controller.isLoading) {
            return Column(
              children: [
                const _HomeTop(),
                const Expanded(child: HomeSkeleton()),
              ],
            );
          }

          final error = controller.loadError;
          if (error != null) {
            return Column(
              children: [
                const _HomeTop(),
                Expanded(
                  child: Center(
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
            );
          }

          return Column(
            children: [
              const _HomeTop(),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1180),
                    child: RefreshIndicator(
                      onRefresh: controller.reload,
                      color: AppColors.primary,
                      backgroundColor: AppColors.card,
                      child: CustomScrollView(
                        key: const PageStorageKey<String>('home-scroll'),
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        slivers: [
                          SliverToBoxAdapter(
                            child: HomeHeader(controller: controller),
                          ),
                          const SliverToBoxAdapter(
                            child: SizedBox(height: 20),
                          ),
                          SliverToBoxAdapter(
                            child: DealsSection(controller: controller),
                          ),
                          const SliverToBoxAdapter(
                            child: SizedBox(height: 22),
                          ),
                          SliverToBoxAdapter(
                            child: CategoryStrip(controller: controller),
                          ),
                          const SliverToBoxAdapter(
                            child: SizedBox(height: 18),
                          ),
                          SliverToBoxAdapter(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              child: SectionHeader(
                                title: 'All restaurants',
                                subtitle: 'Top picks near you',
                                actionLabel: 'See all',
                                onAction: controller.goToBrowse,
                              ),
                            ),
                          ),
                          const SliverToBoxAdapter(
                            child: SizedBox(height: 10),
                          ),
                          SliverPadding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 16),
                            sliver: SliverToBoxAdapter(
                              child: Obx(
                                () => RestaurantCollection(
                                  restaurants: controller.visibleRestaurants,
                                  controller: controller,
                                  heroPrefix: 'home',
                                ),
                              ),
                            ),
                          ),
                          const SliverToBoxAdapter(child: AppFooter()),
                          const SliverToBoxAdapter(
                            child: SizedBox(height: 24),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _HomeTop extends StatelessWidget {
  const _HomeTop();
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: const AppTopBar(),
      ),
    );
  }
}
