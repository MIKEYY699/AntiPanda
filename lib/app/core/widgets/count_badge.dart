import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'motion.dart';

/// Small circular count badge used on cart actions.
class CountBadge extends StatelessWidget {
  const CountBadge(
    this.count, {
    super.key,
    this.max = 9,
    this.minSize = 15,
    this.padding = const EdgeInsets.all(3),
    this.color,
    this.textStyle = const TextStyle(
      color: Colors.white,
      fontSize: 10,
      height: 1.1,
      fontWeight: FontWeight.w800,
    ),
  });

  final int count;
  final int max;
  final double minSize;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final TextStyle textStyle;

  @override
  Widget build(BuildContext context) {
    return Pop(
      child: Container(
        key: ValueKey(count),
        padding: padding,
        constraints: BoxConstraints(minWidth: minSize, minHeight: minSize),
        decoration: BoxDecoration(
          color: color ?? AppColors.primaryFill,
          shape: BoxShape.circle,
        ),
        child: Text(
          count > max ? '$max+' : '$count',
          textAlign: TextAlign.center,
          style: textStyle,
        ),
      ),
    );
  }
}
