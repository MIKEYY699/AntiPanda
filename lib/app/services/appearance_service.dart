import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/theme/app_colors.dart';
import 'storage_service.dart';

/// Light, dark, or the same as the phone. Saved on this phone.
class AppearanceService extends GetxService with WidgetsBindingObserver {
  static const _key = 'directbite.appearance.v1';

  final StorageService _storage = Get.find<StorageService>();
  final mode = ThemeMode.system.obs;

  /// What is on screen now, after [mode] and the phone's own setting.
  final isDark = false.obs;

  static const labels = <ThemeMode, String>{
    ThemeMode.system: 'Same as phone',
    ThemeMode.light: 'Light',
    ThemeMode.dark: 'Dark',
  };

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    final saved = _storage.readString(_key);
    mode.value =
        ThemeMode.values.firstWhereOrNull((mode) => mode.name == saved) ??
        ThemeMode.system;
    AppColors.isDark = isDark.value = _wantsDark;
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangePlatformBrightness() => _apply();

  void setMode(ThemeMode value) {
    mode.value = value;
    _storage.write(_key, value.name);
    _apply();
  }

  bool get _wantsDark => switch (mode.value) {
    ThemeMode.light => false,
    ThemeMode.dark => true,
    ThemeMode.system =>
      WidgetsBinding.instance.platformDispatcher.platformBrightness ==
          Brightness.dark,
  };

  void _apply() {
    if (_wantsDark == isDark.value) return;
    AppColors.isDark = isDark.value = _wantsDark;
    // Colours are read while building, so everything on screen, including
    // pages below this one and constant widgets, has to build again.
    WidgetsBinding.instance.rootElement?.visitChildren(_rebuild);
  }

  void _rebuild(Element element) {
    element.markNeedsBuild();
    element.visitChildren(_rebuild);
  }
}
