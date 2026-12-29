import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'motion.dart';

/// Compact label/value row shared by cart and receipt summaries.
class SummaryRow extends StatelessWidget {
  const SummaryRow(
    this.label,
    this.value, {
    super.key,
    this.valueColor,
    this.labelStyle,
    this.valueStyle,
    this.gap = 8,
    this.padding = const EdgeInsets.only(bottom: 7),
  });

  final String label;
  final String value;
  final Color? valueColor;
  final TextStyle? labelStyle;
  final TextStyle? valueStyle;
  final double gap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style:
                  labelStyle ??
                  TextStyle(
                    fontSize: 13.5,
                    height: 1.3,
                    fontWeight: FontWeight.w500,
                    color: AppColors.mutedForeground,
                  ),
            ),
          ),
          if (gap > 0) SizedBox(width: gap),
          LiveText(
            value,
            style:
                valueStyle ??
                TextStyle(
                  fontSize: 13.5,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                  color: valueColor ?? AppColors.foreground,
                ),
          ),
        ],
      ),
    );
  }
}
