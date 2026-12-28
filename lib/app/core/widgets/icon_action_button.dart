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
    this.color = AppColors.card,
    this.borderColor = AppColors.border,
    this.foreground = AppColors.foreground,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final double size;
  final double iconSize;
  final Color color;
  final Color? borderColor;
  final Color foreground;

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
              color: color,
              borderRadius: BorderRadius.circular(12),
              border: borderColor == null
                  ? null
                  : Border.all(color: borderColor!),
            ),
            child: Icon(icon, size: iconSize, color: foreground),
          ),
        ),
      ),
    );
  }
}
