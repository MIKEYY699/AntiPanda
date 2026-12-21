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
import '../widgets/home_hero_carousel.dart';
import '../widgets/home_skeleton.dart';
import '../widgets/popular_dishes.dart';
import '../widgets/recent_favorites.dart';
import '../widgets/restaurant_collection.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  static const _expandScrollOffset = 24.0;
  static const _sheetAnimationDuration = Duration(milliseconds: 280);

  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  final ValueNotifier<double> _heroVisibility = ValueNotifier<double>(1);
  ScrollController? _sheetScroll;
  double _minSheet = 0.72;
  bool _updatingSheet = false;
  bool _sheetExpandedByScroll = false;

  @override
  void initState() {
    super.initState();
    _sheetController.addListener(_handleSheetExtent);
  }

  @override
  void dispose() {
    _detachScrollController();
    _sheetController.removeListener(_handleSheetExtent);
    _sheetController.dispose();
    _heroVisibility.dispose();
    super.dispose();
  }

  void _bindScrollController(ScrollController controller) {
    if (identical(_sheetScroll, controller)) return;
    _detachScrollController();
    _sheetScroll = controller;
    controller.addListener(_handleContentScroll);
  }

  void _detachScrollController() {
    _sheetScroll?.removeListener(_handleContentScroll);
    _sheetScroll = null;
  }

  double _progressFromExtent(double extent) {
    final span = (1.0 - _minSheet).clamp(0.01, 1.0);
    return ((extent - _minSheet) / span).clamp(0.0, 1.0).toDouble();
  }

  void _setHeroVisibility(double progress) {
    final next = (1 - Curves.ease.transform(progress))
        .clamp(0.0, 1.0)
        .toDouble();
    if ((next - _heroVisibility.value).abs() < 0.01) return;
    _heroVisibility.value = next;
  }

  void _handleSheetExtent() {
    if (!_sheetController.isAttached) return;
    final progress = _progressFromExtent(_sheetController.size);
    _setHeroVisibility(progress);
    if (!_updatingSheet) {
      if (progress >= 0.98) {
        _sheetExpandedByScroll = true;
      } else if (progress <= 0.02) {
        _sheetExpandedByScroll = false;
      }
    }
  }

  void _handleContentScroll() {
    final scroll = _sheetScroll;
    if (_updatingSheet || scroll == null || !scroll.hasClients) return;
    if (!_sheetController.isAttached) return;

    final offset = scroll.offset;
    if (offset > _expandScrollOffset && !_sheetExpandedByScroll) {
      _sheetExpandedByScroll = true;
      _animateSheetTo(1.0);
      return;
    }

    if (offset <= 0 && _sheetExpandedByScroll) {
      _sheetExpandedByScroll = false;
      _animateSheetTo(_minSheet);
    }
  }

  void _animateSheetTo(double target) {
    if (!_sheetController.isAttached) return;
    if ((_sheetController.size - target).abs() < 0.01) return;
    _updatingSheet = true;
    _sheetController
        .animateTo(
          target,
          duration: _sheetAnimationDuration,
          curve: Curves.easeOutCubic,
        )
        .whenComplete(() {
          _updatingSheet = false;
          if (_sheetController.isAttached) {
            _setHeroVisibility(_progressFromExtent(_sheetController.size));
          }
        });
  }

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
              // Soft tint behind the app bar and hero.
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
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final bodyHeight = constraints.maxHeight;
                        final desiredGap = (bodyHeight * 0.28)
                            .clamp(190.0, 230.0)
                            .toDouble();
                        _minSheet = ((bodyHeight - desiredGap) / bodyHeight)
                            .clamp(0.60, 0.82)
                            .toDouble();
                        final heroGap = bodyHeight * (1 - _minSheet);

                        return Stack(
                          children: [
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              height: heroGap,
                              child: ValueListenableBuilder<double>(
                                valueListenable: _heroVisibility,
                                builder: (context, visibility, _) {
                                  return HomeHeroCarousel(
                                    visibility: visibility,
                                    bannerHeight: (heroGap - 18)
                                        .clamp(150.0, 220.0)
                                        .toDouble(),
                                  );
                                },
                              ),
                            ),
                            Positioned.fill(
                              child: DraggableScrollableSheet(
                                controller: _sheetController,
                                initialChildSize: _minSheet,
                                minChildSize: _minSheet,
                                maxChildSize: 1.0,
                                snap: true,
                                snapSizes: [_minSheet, 1.0],
                                builder: (context, scrollController) {
                                  _bindScrollController(scrollController);
                                  return Container(
                                    decoration: const BoxDecoration(
                                      color: AppColors.background,
                                      borderRadius: BorderRadius.vertical(
                                        top: Radius.circular(26),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Color(0x12000000),
                                          blurRadius: 18,
                                          offset: Offset(0, -4),
                                        ),
                                      ],
                                    ),
                                    child: ClipRRect(
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(26),
                                      ),
                                      child: RefreshIndicator(
                                        onRefresh: controller.reload,
                                        color: AppColors.primary,
                                        backgroundColor: AppColors.card,
                                        child: CustomScrollView(
                                          controller: scrollController,
                                          key: const PageStorageKey<String>(
                                            'home-scroll',
                                          ),
                                          physics: const BouncingScrollPhysics(
                                            parent:
                                                AlwaysScrollableScrollPhysics(),
                                          ),
                                          slivers: [
                                            SliverToBoxAdapter(
                                              child: Center(
                                                child: Container(
                                                  margin: const EdgeInsets.only(
                                                    top: 10,
                                                    bottom: 2,
                                                  ),
                                                  width: 42,
                                                  height: 5,
                                                  decoration: BoxDecoration(
                                                    color: AppColors.border,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          999,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            SliverToBoxAdapter(
                                              child: HomeHeader(
                                                controller: controller,
                                              ),
                                            ),
                                            const SliverToBoxAdapter(
                                              child: SizedBox(height: 20),
                                            ),
                                            SliverToBoxAdapter(
                                              child: DealsSection(
                                                controller: controller,
                                              ),
                                            ),
                                            const SliverToBoxAdapter(
                                              child: SizedBox(height: 22),
                                            ),
                                            SliverToBoxAdapter(
                                              child: CategoryStrip(
                                                controller: controller,
                                              ),
                                            ),
                                            const SliverToBoxAdapter(
                                              child: SizedBox(height: 18),
                                            ),
                                            SliverToBoxAdapter(
                                              child: FilterBar(
                                                controller: controller,
                                              ),
                                            ),
                                            SliverToBoxAdapter(
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 16,
                                                    ),
                                                child: SectionHeader(
                                                  title: 'All restaurants',
                                                  subtitle:
                                                      controller
                                                          .hasActiveFilters
                                                      ? 'Filtered by your selection'
                                                      : 'Top picks near you',
                                                  actionLabel: 'See all',
                                                  onAction:
                                                      controller.goToBrowse,
                                                ),
                                              ),
                                            ),
                                            const SliverToBoxAdapter(
                                              child: SizedBox(height: 10),
                                            ),
                                            SliverPadding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                  ),
                                              sliver: SliverToBoxAdapter(
                                                child: Obx(
                                                  () => RestaurantCollection(
                                                    restaurants: controller
                                                        .visibleRestaurants,
                                                    controller: controller,
                                                    heroPrefix: 'home',
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SliverToBoxAdapter(
                                              child: SizedBox(height: 26),
                                            ),
                                            SliverToBoxAdapter(
                                              child: PopularDishes(
                                                controller: controller,
                                              ),
                                            ),
                                            const SliverToBoxAdapter(
                                              child: SizedBox(height: 26),
                                            ),
                                            SliverToBoxAdapter(
                                              child: RecentFavorites(
                                                controller: controller,
                                              ),
                                            ),
                                            const SliverToBoxAdapter(
                                              child: AppFooter(),
                                            ),
                                            const SliverToBoxAdapter(
                                              child: SizedBox(height: 24),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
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
