import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme/app_colors.dart';

/// Shared confirmation dialog used for destructive or cart-replacing actions.
class AppDialogs {
  const AppDialogs._();

  static Future<bool?> confirm({
    required String title,
    required String message,
    required String confirmLabel,
    String cancelLabel = 'Cancel',
    Color buttonColor = AppColors.primary,
    VoidCallback? onConfirm,
  }) {
    return Get.defaultDialog<bool>(
      title: title,
      middleText: message,
      textCancel: cancelLabel,
      textConfirm: confirmLabel,
      confirmTextColor: Colors.white,
      buttonColor: buttonColor,
      radius: 18,
      titleStyle: const TextStyle(
        fontWeight: FontWeight.w800,
        color: AppColors.foreground,
      ),
      middleTextStyle: const TextStyle(
        color: AppColors.mutedForeground,
        height: 1.45,
      ),
      onCancel: () => Get.back<bool>(),
      onConfirm: () {
        Get.back<bool>();
        onConfirm?.call();
      },
    );
  }
}
