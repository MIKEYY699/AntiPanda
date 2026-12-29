import 'dart:io';

import 'package:directbite/app/data/repositories/demo_repository.dart';
import 'package:directbite/app/modules/home/controllers/home_controller.dart';
import 'package:directbite/app/modules/home/widgets/home_search_button.dart';
import 'package:directbite/app/modules/shell/controllers/shell_controller.dart';
import 'package:directbite/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

/// Test files run at the same time, so each needs its own storage folder.
final storageFolder = Directory.systemTemp
    .createTempSync('directbite_test')
    .path;

/// Home hands searching and filtering over to Browse.
void main() {
  tearDown(() => Get.reset());

  Future<HomeController> open(WidgetTester tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => storageFolder,
        );
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await GetStorage.init();
      await GetStorage().erase();
      await tester.pumpWidget(const DirectBiteApp());
      final repo = Get.find<DemoRepository>();
      for (var i = 0; i < 50 && !repo.ready.value; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 1)); // the cards fade in
    return Get.find<HomeController>();
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  }

  int tab() => Get.find<ShellController>().currentIndex.value;

  testWidgets('a cuisine opens Browse with only that cuisine', (tester) async {
    final home = await open(tester);
    home.openNowOnly.value = true; // left over from an earlier visit
    final cuisine = home.homeCuisines.first;
    await tester.tap(find.text(cuisine.label).first);
    await settle(tester);
    expect(tab(), ShellController.browseTab);
    expect(home.activeCategory.value, cuisine.id);
    expect(home.openNowOnly.value, isFalse);
    expect(home.visibleRestaurants.length, cuisine.count);
    await close(tester);
  });

  testWidgets('search opens Browse ready for typing', (tester) async {
    final home = await open(tester);
    await tester.tap(find.byType(HomeSearchButton));
    await settle(tester);
    expect(tab(), ShellController.browseTab);
    expect(home.searchFocus.hasFocus, isTrue);

    Get.find<ShellController>().changeTab(ShellController.homeTab);
    await settle(tester);
    expect(home.searchFocus.hasFocus, isFalse);
    await close(tester);
  });

  testWidgets('the address hides on scrolling down, search stays', (
    tester,
  ) async {
    await open(tester);
    tester.view.physicalSize = const Size(400, 800);
    await settle(tester);
    final list = find.byKey(const PageStorageKey<String>('home-scroll'));
    double top(Finder finder) => tester.getTopLeft(finder.first).dy;
    final address = find.text('Add your address').hitTestable();
    final search = find.byType(HomeSearchButton);
    expect(address, findsOneWidget);
    final searchBefore = top(search);

    await tester.drag(list, const Offset(0, -500));
    await settle(tester);
    expect(address, findsNothing);
    expect(search.hitTestable(), findsOneWidget);
    expect(top(search), lessThan(searchBefore));

    // A short scroll up is enough, without going back to the top.
    await tester.drag(list, const Offset(0, 60));
    await settle(tester);
    expect(address, findsOneWidget);
    expect(top(search), searchBefore);
    await close(tester);
  });

  testWidgets('Browse filters never change Home', (tester) async {
    final home = await open(tester);
    final before = home.homeRestaurants.map((r) => r.id).toList();
    expect(before, hasLength(5));
    expect(home.homeDeals.every((deal) => deal.restaurant.isOpen), isTrue);
    home.setSearch('pizza');
    home.toggleOffers();
    expect(home.homeRestaurants.map((r) => r.id), before);

    await tester.tap(find.text('See all ${home.totalCount} restaurants'));
    await settle(tester);
    expect(home.visibleRestaurants, hasLength(home.totalCount));
    await close(tester);
  });

  testWidgets('the heart on a Browse card saves without opening it', (
    tester,
  ) async {
    final home = await open(tester);
    home.browseAll();
    await settle(tester);
    final first = home.visibleRestaurants.first;
    await tester.tap(find.byTooltip('Save to favourites').first);
    await settle(tester);
    expect(home.isFavorite(first), isTrue);
    expect(Get.currentRoute, isNot(contains(first.slug)));
    expect(tester.takeException(), isNull);
    // Let the "saved" message leave the screen.
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await close(tester);
  });

  testWidgets('Browse cards fit in columns with large text', (tester) async {
    final home = await open(tester);
    tester.view.physicalSize = const Size(1100, 2400);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    home.browseAll();
    await settle(tester);
    expect(find.byType(GridView), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester);
  });
}
