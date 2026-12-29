import 'package:flutter/material.dart';

/// DirectBite palette - warm, premium, restaurant-focused.
///
/// Every colour has a light and a dark value, so these cannot be used in
/// `const` widgets. Names ending in "Fill" stay dark enough for white text.
class AppColors {
  AppColors._();

  /// Set by the appearance service, which also redraws the app.
  static bool isDark = false;

  static Color _pick(int light, int dark) => Color(isDark ? dark : light);

  static Color get background => _pick(0xFFFAF7F2, 0xFF17110E);

  /// Text and icons.
  static Color get foreground => _pick(0xFF2A1F1A, 0xFFF5EDE4);

  /// Dark bars that carry white text: messages, View cart.
  static Color get inverse => _pick(0xFF2A1F1A, 0xFF44352D);

  /// Orange text, icons and outlines.
  static Color get primary => _pick(0xFFC8421B, 0xFFF0805A);

  /// Orange behind white text.
  static Color get primaryFill => _pick(0xFFC8421B, 0xFFC8421B);
  static Color get primaryPressed => _pick(0xFFA63514, 0xFFA63514);

  /// Text on [primarySoft].
  static Color get primaryDark => _pick(0xFFA63514, 0xFFFFB79C);
  static Color get primarySoft => _pick(0xFFFBE7DF, 0xFF3D2218);
  static Color get secondary => _pick(0xFFF1E9DD, 0xFF342822);
  static Color get accent => _pick(0xFF3F5B3A, 0xFF9CC194);

  /// Green behind white text.
  static Color get accentFill => _pick(0xFF3F5B3A, 0xFF3F5B3A);
  static Color get accentSoft => _pick(0xFFE7EFE3, 0xFF25321F);
  static Color get muted => _pick(0xFFF1EBE1, 0xFF2C221D);
  static Color get mutedForeground => _pick(0xFF7A6A5F, 0xFFB3A297);
  static Color get card => _pick(0xFFFFFFFF, 0xFF221A16);
  static Color get border => _pick(0xFFE8DFD1, 0xFF3A2D26);
  static Color get success => _pick(0xFF2F7D4F, 0xFF6FCF97);

  /// Green behind a white icon.
  static Color get successFill => _pick(0xFF2F7D4F, 0xFF2F7D4F);
  static Color get successSoft => _pick(0xFFE3F2E8, 0xFF1B3325);
  static Color get warning => _pick(0xFFA86400, 0xFFF0B052);

  /// Text on [warningSoft].
  static Color get warningText => _pick(0xFF8A6410, 0xFFF0C36A);
  static Color get warningSoft => _pick(0xFFFBF1E0, 0xFF3A2C14);

  /// Red text, icons and outlines.
  static Color get destructive => _pick(0xFFB3261E, 0xFFFF8A80);

  /// Red behind white text.
  static Color get destructiveFill => _pick(0xFFB3261E, 0xFFB3261E);
  static Color get destructiveSoft => _pick(0xFFFBE5E3, 0xFF421F1C);

  /// The two ends of the order confirmation header.
  static Color get confirmedStart => _pick(0xFFEFF8F2, 0xFF1E2C22);
  static Color get confirmedEnd => _pick(0xFFFFF5EF, 0xFF2E211A);
  static Color get shadow => _pick(0x162A1F1A, 0x40000000);

  /// Under every card and tile: 8% black. Dark mode needs more to show at all.
  static Color get cardShadow => _pick(0x14000000, 0x59000000);
  static Color get shadowStrong => _pick(0x2A2A1F1A, 0x66000000);
  static Color get navShadow => _pick(0x242A1F1A, 0x66000000);
  static Color get navShadowSoft => _pick(0x122A1F1A, 0x33000000);
}
