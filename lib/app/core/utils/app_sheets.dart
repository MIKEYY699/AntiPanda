import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme/app_theme.dart';

/// Shared bottom-sheet launch configuration for the whole app.
class AppSheets {
  const AppSheets._();

  static void show(Widget sheet) {
    Get.bottomSheet<void>(
      // Not the theme from when it opened, which a change would leave behind.
      Builder(
        builder: (_) => Theme(data: AppTheme.current, child: sheet),
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
    );
  }

  /// Closes the current sheet, then opens [sheet] after the dismiss animation.
  static Future<void> replaceWith(Widget sheet) async {
    Get.back<void>();
    await Future<void>.delayed(const Duration(milliseconds: 220));
    show(sheet);
  }
}
