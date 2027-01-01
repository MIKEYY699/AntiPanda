import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/empty_state.dart';
import '../controllers/home_controller.dart';
import '../widgets/cuisine_row.dart';
import '../widgets/home_banner.dart';
import '../widgets/home_deals.dart';
import '../widgets/home_dishes.dart';
import '../widgets/home_restaurants.dart';
import '../widgets/home_header.dart';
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
      body: Obx(() {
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
              SizedBox(
                height: HomeHeader.maxHeight(context),
                child: HomeHeader(onSearch: controller.openSearch),
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: error == null
                        ? const HomeSkeleton()
                        : SingleChildScrollView(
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
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({required this.controller});

  final HomeController controller;

  /// Never leaves the header half open: it goes on to the nearest end.
  bool _finishHeader(
    BuildContext context,
    ScrollEndNotification end,
    double range,
  ) {
    final offset = end.metrics.pixels;
    final scrolled = end.context;
    if (end.depth != 0 || offset <= 0 || offset >= range || scrolled == null) {
      return false;
    }
    final target = offset < range / 2 ? 0.0 : range;
    if (end.metrics.maxScrollExtent < target) return false;
    // Scrolling cannot start again until this one has fully ended.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scrolled.mounted) return;
      final position = Scrollable.of(scrolled).position;
      if (position.isScrollingNotifier.value) return;
      if (Motion.isOff(scrolled)) return position.jumpTo(target);
      position.animateTo(target, duration: Motion.normal, curve: Motion.curve);
    });
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final headerHeight = HomeHeader.maxHeight(context);
    final side = math.max(0.0, (MediaQuery.sizeOf(context).width - 720) / 2);
    return RefreshIndicator(
      edgeOffset: headerHeight,
      onRefresh: controller.reload,
      color: AppColors.primary,
      backgroundColor: AppColors.card,
      child: NotificationListener<ScrollEndNotification>(
        onNotification: (end) => _finishHeader(
          context,
          end,
          headerHeight - HomeHeader.minHeight(context),
        ),
        child: CustomScrollView(
          key: const PageStorageKey<String>('home-scroll'),
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: HomeHeaderDelegate(
                minExtent: HomeHeader.minHeight(context),
                maxExtent: headerHeight,
                onSearch: controller.openSearch,
                hints: [
                  for (final cuisine in controller.homeCuisines.take(6))
                    cuisine.label,
                ],
                isDark: AppColors.isDark,
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: side),
              sliver: SliverList.list(
                children: [
                  const SizedBox(height: 10),
                  Reveal(
                    id: 0,
                    index: 0,
                    child: CuisineRow(controller: controller),
                  ),
                  Reveal(id: 1, index: 1, child: const HomeBanner()),
                  Reveal(
                    id: 2,
                    index: 2,
                    child: HomeDeals(controller: controller),
                  ),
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
            ),
          ],
        ),
      ),
    );
  }
}
