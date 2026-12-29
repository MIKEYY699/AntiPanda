import 'package:flutter/material.dart';

import 'app_colors.dart';

/// The two text styles used for almost everything inside lists and cards.
class AppText {
  AppText._();

  static TextStyle get name => TextStyle(
    fontSize: 14.5,
    height: 1.3,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.1,
    color: AppColors.foreground,
  );

  static TextStyle get detail => TextStyle(
    fontSize: 12.5,
    height: 1.4,
    fontWeight: FontWeight.w500,
    color: AppColors.mutedForeground,
  );
}
