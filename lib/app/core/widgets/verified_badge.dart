import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class VerifiedBadge extends StatelessWidget {
  const VerifiedBadge({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.verified_rounded,
          size: compact ? 13 : 15,
          color: AppColors.accent,
        ),
        const SizedBox(width: 3),
        Text(
          'Verified',
          style: TextStyle(
            color: AppColors.accent,
            fontSize: compact ? 10 : 11,
            fontWeight: FontWeight.w800,
            height: 1.1,
          ),
        ),
      ],
    );
  }
}
