import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Shared bottom-sheet launch configuration for the whole app.
class AppSheets {
  const AppSheets._();

  static void show(Widget sheet) {
    Get.bottomSheet<void>(
      sheet,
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
