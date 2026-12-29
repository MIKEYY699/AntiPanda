import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'motion.dart';

class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.onRemove,
    this.min = 1,
    this.max = 20,
    this.compact = false,
  });

  final int value;
  final ValueChanged<int> onChanged;

  /// When given, the minus becomes a bin at [min] and calls this.
  final VoidCallback? onRemove;
  final int min;
  final int max;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 30.0 : 36.0;
    final removes = onRemove != null && value <= min;
    return Container(
      height: size,
      decoration: BoxDecoration(
        color: AppColors.muted,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            icon: removes ? Icons.delete_outline_rounded : Icons.remove_rounded,
            tooltip: removes ? 'Remove item' : 'One less',
            size: size,
            enabled: removes || value > min,
            onTap: removes ? onRemove! : () => onChanged(value - 1),
          ),
          SizedBox(
            width: compact ? 24 : 30,
            child: Center(
              child: LiveText(
                '$value',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: compact ? 12 : 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.foreground,
                ),
              ),
            ),
          ),
          _StepButton(
            icon: Icons.add_rounded,
            tooltip: 'One more',
            size: size,
            enabled: value < max,
            onTap: () => onChanged(value + 1),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.size,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final double size;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: size,
          height: size,
          child: Tooltip(
            message: tooltip,
            child: Pop(
              child: Icon(
                icon,
                key: ValueKey(icon),
                size: size * 0.46,
                color: enabled ? AppColors.foreground : AppColors.border,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
