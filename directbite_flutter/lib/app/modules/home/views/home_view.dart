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
import '../widgets/filter_bar.dart';
import '../widgets/home_header.dart';
import '../widgets/home_skeleton.dart';
import '../widgets/popular_dishes.dart';
import '../widgets/recent_favorites.dart';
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

          return Stack(
            children: [
              // Hero area behind the sheet
              Container(
                height: 260,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFBE7DF), AppColors.background],
                  ),
                ),
              ),
              Column(
                children: [
                  const _HomeTop(),
                  Expanded(
                    child: DraggableScrollableSheet(
                      initialChildSize: 0.93,
                      minChildSize: 0.93,
                      maxChildSize: 1.0,
                      snap: true,
                      snapSizes: const [0.93, 1.0],
                      builder: (context, scrollController) {
                        return Container(
                          decoration: const BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                            boxShadow: [
                              BoxShadow(color: Color(0x12000000), blurRadius: 18, offset: Offset(0, -4)),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
                            child: RefreshIndicator(
                              onRefresh: controller.reload,
                              color: AppColors.primary,
                              backgroundColor: AppColors.card,
                              child: CustomScrollView(
                                controller: scrollController,
                                key: const PageStorageKey<String>('home-scroll'),
                                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                                slivers: [
                                  SliverToBoxAdapter(
                                    child: Center(
                                      child: Container(
                                        margin: const EdgeInsets.only(top: 10, bottom: 2),
                                        width: 42,
                                        height: 5,
                                        decoration: BoxDecoration(
                                          color: AppColors.border,
                                          borderRadius: BorderRadius.circular(999),
                                        ),
                                      ),
                                    ),
                                  ),
                                  SliverToBoxAdapter(child: HomeHeader(controller: controller)),
                                  const SliverToBoxAdapter(child: SizedBox(height: 20)),
                                  SliverToBoxAdapter(child: DealsSection(controller: controller)),
                                  const SliverToBoxAdapter(child: SizedBox(height: 22)),
                                  SliverToBoxAdapter(child: CategoryStrip(controller: controller)),
                                  const SliverToBoxAdapter(child: SizedBox(height: 18)),
                                  SliverToBoxAdapter(child: FilterBar(controller: controller)),
                                  SliverToBoxAdapter(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 16),
                                      child: SectionHeader(
                                        title: 'All restaurants',
                                        subtitle: controller.hasActiveFilters
                                            ? 'Filtered by your selection'
                                            : 'Top picks near you',
                                        actionLabel: 'See all',
                                        onAction: controller.goToBrowse,
                                      ),
                                    ),
                                  ),
                                  const SliverToBoxAdapter(child: SizedBox(height: 10)),
                                  SliverPadding(
                                    padding: const EdgeInsets.symmetric(horizontal: 16),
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
                                  const SliverToBoxAdapter(child: SizedBox(height: 26)),
                                  SliverToBoxAdapter(child: PopularDishes(controller: controller)),
                                  const SliverToBoxAdapter(child: SizedBox(height: 26)),
                                  SliverToBoxAdapter(child: RecentFavorites(controller: controller)),
                                  const SliverToBoxAdapter(child: AppFooter()),
                                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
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
