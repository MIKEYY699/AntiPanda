import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Square top-bar action button with a tooltip and rounded ink surface.
class IconActionButton extends StatelessWidget {
  const IconActionButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.size = 38,
    this.iconSize = 18,
    this.onColor = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final double size;
  final double iconSize;

  /// White on a coloured bar.
  final bool onColor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: onColor
                  ? Colors.white.withValues(alpha: 0.16)
                  : AppColors.card,
              borderRadius: BorderRadius.circular(12),
              border: onColor ? null : Border.all(color: AppColors.border),
            ),
            child: Icon(
              icon,
              size: iconSize,
              color: onColor ? Colors.white : AppColors.foreground,
            ),
          ),
        ),
      ),
    );
  }
}
