import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../account/views/account_view.dart';
import '../../cart/views/cart_view.dart';
import '../../home/views/browse_view.dart';
import '../../home/views/home_view.dart';
import '../../orders/views/orders_view.dart';
import '../../../services/cart_service.dart';
import '../controllers/shell_controller.dart';
import '../widgets/app_bottom_nav.dart';
import '../../../core/widgets/motion.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late final PageController _pageController;
  late final ShellController _shell;
  late final Worker _tabWorker;

  @override
  void initState() {
    super.initState();
    _shell = Get.find<ShellController>();
    _pageController = PageController(initialPage: _shell.currentIndex.value);
    _tabWorker = ever<int>(_shell.currentIndex, (index) {
      // Or the keyboard of the last screen opens again over the next one.
      FocusManager.instance.primaryFocus?.unfocus();
      if (!_pageController.hasClients) return;
      final currentPage = _pageController.page?.round() ?? 0;
      if (currentPage == index) return;
      // TabFade plays the change. Sliding would rush past the tabs between.
      _pageController.jumpToPage(index);
    });
  }

  @override
  void dispose() {
    _tabWorker.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = Get.find<CartService>();

    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      body: Obx(
        () => TabFade(
          index: _shell.currentIndex.value,
          child: PageView(
            controller: _pageController,
            physics: const NeverScrollableScrollPhysics(),
            onPageChanged: _shell.changeTab,
            children: const [
              _KeepAlivePage(tab: 0, child: HomeView()),
              _KeepAlivePage(tab: 1, child: BrowseView()),
              _KeepAlivePage(tab: 2, child: CartView()),
              _KeepAlivePage(tab: 3, child: OrdersView()),
              _KeepAlivePage(tab: 4, child: AccountView()),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Obx(
        () => SafeArea(
          top: false,
          left: false,
          right: false,
          minimum: const EdgeInsets.only(bottom: 10),
          child: AppBottomNav(
            currentIndex: _shell.currentIndex.value,
            cartCount: cart.itemCount,
            onTap: _shell.changeTab,
          ),
        ),
      ),
    );
  }
}

class _KeepAlivePage extends StatefulWidget {
  const _KeepAlivePage({required this.tab, required this.child});

  final int tab;
  final Widget child;

  @override
  State<_KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<_KeepAlivePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final shell = Get.find<ShellController>();
    // Nothing moves on a tab that is not open.
    return Obx(
      () => TickerMode(
        enabled: shell.currentIndex.value == widget.tab,
        child: widget.child,
      ),
    );
  }
}
