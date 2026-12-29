import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme/app_colors.dart';

/// Small, consistent floating feedback used across the app.
class AppFeedback {
  AppFeedback._();

  static void success(String message) =>
      _show(message, AppColors.success, Icons.check_circle_rounded);

  static void info(String message) =>
      _show(message, AppColors.accent, Icons.info_rounded);

  static void error(String message) =>
      _show(message, AppColors.destructive, Icons.error_rounded);

  static void addedToCart(String itemName) =>
      success('$itemName added to cart');

  static void _show(String message, Color accent, IconData icon) {
    try {
      if (Get.isSnackbarOpen) Get.closeCurrentSnackbar();
    } catch (_) {}
    Get.showSnackbar(
      GetSnackBar(
        messageText: Row(
          children: [
            Icon(icon, size: 19, color: accent),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.inverse,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        borderRadius: 16,
        duration: const Duration(milliseconds: 2800),
        snackPosition: SnackPosition.BOTTOM,
        // Swiping it away would need an invisible area around it that also
        // blocks the tab bar below. It leaves by itself soon enough.
        isDismissible: false,
        boxShadows: [
          BoxShadow(
            color: AppColors.shadowStrong,
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
    );
  }
}
