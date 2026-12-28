import 'package:get/get.dart';

class ShellController extends GetxController {
  final RxInt currentIndex = 0.obs;

  static const homeTab = 0;
  static const browseTab = 1;
  static const cartTab = 2;
  static const ordersTab = 3;
  static const accountTab = 4;

  void changeTab(int index) {
    if (index < 0 || index > 4) return;
    if (currentIndex.value == index) return;
    currentIndex.value = index;
  }

  void goHome() => changeTab(homeTab);

  void goToBrowse() => changeTab(browseTab);

  void goToCart() => changeTab(cartTab);
}

