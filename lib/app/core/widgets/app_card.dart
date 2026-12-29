import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'motion.dart';

/// The soft shadow below everything that looks like a card.
class CardShadow extends StatelessWidget {
  const CardShadow({super.key, required this.radius, required this.child});

  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: AppColors.cardShadow,
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: child,
  );
}

/// Consistent rounded surface used by cards across the app.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
    this.radius = 20,
    this.borderColor,
    this.showBorder = true,
    this.clipBehavior = Clip.antiAlias,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final double radius;
  final Color? borderColor;
  final bool showBorder;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    if (onTap == null) return _surface(null);
    return PressScale(builder: _surface);
  }

  Widget _surface(ValueChanged<bool>? onHighlightChanged) {
    return CardShadow(
      radius: radius,
      child: Material(
        color: color ?? AppColors.card,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: clipBehavior,
        child: InkWell(
          onTap: onTap,
          onHighlightChanged: onHighlightChanged,
          borderRadius: BorderRadius.circular(radius),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: showBorder
                  ? Border.all(color: borderColor ?? AppColors.border, width: 1)
                  : null,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
