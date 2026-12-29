import 'dart:io';

import 'package:directbite/app/data/models/cart_models.dart';
import 'package:directbite/app/data/repositories/demo_repository.dart';
import 'package:directbite/app/modules/shell/controllers/shell_controller.dart';
import 'package:directbite/app/routes/app_routes.dart';
import 'package:directbite/app/services/app_state_service.dart';
import 'package:directbite/app/services/cart_service.dart';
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

/// Opens every main screen of the sample menu on a small phone, with normal and
/// large system text, and fails if anything runs off the edge.
void main() {
  tearDown(() => Get.reset());

  for (final textScale in [1.0, 1.3]) {
    testWidgets('fits a 320-wide phone at text size $textScale', (
      tester,
    ) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => storageFolder,
          );
      await tester.runAsync(() async {
        for (final family in ['PlusJakartaSans', 'Roboto', 'FlutterTest']) {
          final loader = FontLoader(family)
            ..addFont(
              rootBundle.load('assets/fonts/PlusJakartaSans-Variable.ttf'),
            );
          await loader.load();
        }
        await GetStorage.init();
        await GetStorage().erase();
      });
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      final problems = <String>{};
      var screen = '';
      final original = FlutterError.onError;
      FlutterError.onError = (details) {
        final text = details.exceptionAsString();
        if (text.contains('overflowed')) {
          final where = RegExp(r'lib/[^ ]+\.dart:\d+')
              .firstMatch(details.toString())
              ?.group(0);
          problems.add('$screen: ${text.split('\n').first} $where');
        }
      };

      Future<void> look(String name) async {
        screen = name;
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
        for (var i = 0; i < 9; i++) {
          await tester.dragFrom(const Offset(160, 420), const Offset(0, -330));
          await tester.pump(const Duration(milliseconds: 200));
          await tester.pump(const Duration(milliseconds: 400));
        }
      }

      await tester.runAsync(() async {
        await tester.pumpWidget(const DirectBiteApp());
        final repo = Get.find<DemoRepository>();
        for (var i = 0; i < 50 && !repo.ready.value; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
        expect(repo.ready.value, isTrue);
      });

      final repo = Get.find<DemoRepository>();
      final venue = repo.restaurants.firstWhere((r) => r.isOpen);
      final dish = repo.menuFor(venue.id).items.firstWhere((d) => !d.isOut);
      Get.find<CartService>().addLine(
        venue,
        CartLine(
          lineId: 'l1',
          itemId: dish.id,
          name: dish.name,
          image: '',
          alt: '',
          basePrice: dish.effectivePrice,
          modifiers: const [],
          quantity: 10,
          instructions: 'No onions please',
        ),
      );
      Get.find<AppStateService>().addAddress(
        label: 'Home',
        line: 'House 12, Street 4',
        area: venue.zones.first,
        note: 'Green gate',
      );

      final shell = Get.find<ShellController>();
      await look('home');
      for (final (index, name) in [
        (ShellController.browseTab, 'browse'),
        (2, 'cart'),
        (3, 'orders'),
        (4, 'account'),
      ]) {
        shell.changeTab(index);
        await look(name);
      }
      Get.toNamed(AppRoutes.menu, arguments: venue.slug);
      await look('menu');
      Get.back();
      await tester.pump(const Duration(seconds: 1));
      Get.toNamed(AppRoutes.auth);
      await look('sign in');

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
      FlutterError.onError = original;
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }
}
