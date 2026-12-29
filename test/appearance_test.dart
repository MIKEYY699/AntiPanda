import 'dart:io';

import 'package:directbite/app/core/theme/app_colors.dart';
import 'package:directbite/app/data/repositories/demo_repository.dart';
import 'package:directbite/app/modules/shell/controllers/shell_controller.dart';
import 'package:directbite/app/routes/app_routes.dart';
import 'package:directbite/app/services/appearance_service.dart';
import 'package:directbite/app/services/storage_service.dart';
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

double contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

void main() {
  tearDown(() {
    Get.reset();
    AppColors.isDark = false;
  });

  test('dark text is easy to read on every surface it is used on', () {
    AppColors.isDark = true;
    final pairs = <String, (Color, Color)>{
      for (final (name, surface) in [
        ('background', AppColors.background),
        ('card', AppColors.card),
      ]) ...{
        'foreground on $name': (AppColors.foreground, surface),
        'muted text on $name': (AppColors.mutedForeground, surface),
        'primary on $name': (AppColors.primary, surface),
        'success on $name': (AppColors.success, surface),
        'warning on $name': (AppColors.warning, surface),
        'destructive on $name': (AppColors.destructive, surface),
      },
      'muted': (AppColors.mutedForeground, AppColors.muted),
      'disabled button': (AppColors.mutedForeground, AppColors.secondary),
      'primary soft': (AppColors.primary, AppColors.primarySoft),
      'primary dark': (AppColors.primaryDark, AppColors.primarySoft),
      'accent soft': (AppColors.accent, AppColors.accentSoft),
      'success soft': (AppColors.success, AppColors.successSoft),
      'warning soft': (AppColors.warningText, AppColors.warningSoft),
      'destructive soft': (AppColors.destructive, AppColors.destructiveSoft),
      'white on inverse': (Colors.white, AppColors.inverse),
      'white on primary': (Colors.white, AppColors.primaryFill),
      'white on accent': (Colors.white, AppColors.accentFill),
      'white on success': (Colors.white, AppColors.successFill),
      'white on destructive': (Colors.white, AppColors.destructiveFill),
    };
    pairs.forEach((name, pair) {
      expect(
        contrast(pair.$1, pair.$2),
        greaterThanOrEqualTo(4.5),
        reason: name,
      );
    });
  });

  testWidgets('changing it redraws every page and is remembered', (
    tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => storageFolder,
        );
    tester.view.physicalSize = const Size(400, 1300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.runAsync(() async {
      // The real font: the stand-in used by tests is far wider.
      for (final family in ['PlusJakartaSans', 'FlutterTest']) {
        await (FontLoader(family)..addFont(
              rootBundle.load('assets/fonts/PlusJakartaSans-Variable.ttf'),
            ))
            .load();
      }
      await GetStorage.init();
      await GetStorage().erase();
      await tester.pumpWidget(const DirectBiteApp());
      final repo = Get.find<DemoRepository>();
      for (var i = 0; i < 50 && !repo.ready.value; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    /// Page colours on screen, including pages hidden below the current one.
    Set<Color?> pages() => tester
        .widgetList<Scaffold>(find.byType(Scaffold, skipOffstage: false))
        .map((page) => page.backgroundColor)
        .whereType<Color>()
        .toSet();
    const light = Color(0xFFFAF7F2), dark = Color(0xFF17110E);

    await settle();
    expect(pages(), {light});

    // The phone switches while a restaurant is open on top of Home.
    Get.toNamed(
      AppRoutes.menuOf(Get.find<DemoRepository>().restaurants.first.slug),
    );
    await settle();
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await settle();
    expect(pages(), {dark});
    Get.back<void>();
    await settle();

    // The customer's own choice wins over the phone.
    Get.find<ShellController>().changeTab(ShellController.accountTab);
    await settle();
    await tester.tap(find.text('Appearance'));
    await settle();
    await tester.tap(find.text('Light'));
    await settle();
    expect(pages(), {light});
    expect(Theme.of(Get.context!).brightness, Brightness.light);
    final saved = Get.find<StorageService>().readString(
      'directbite.appearance.v1',
    );
    expect(saved, ThemeMode.light.name);
    await tester.tap(find.text('Dark'));
    await settle();
    expect(pages(), {dark});
    expect(Get.find<AppearanceService>().mode.value, ThemeMode.dark);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  });
}
