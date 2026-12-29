import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'motion.dart';
import 'app_card.dart';

/// A white panel of [LinkRow]s with thin lines between them.
class LinkGroup extends StatelessWidget {
  const LinkGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return CardShadow(
      radius: 16,
      child: Material(
        color: AppColors.card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.border),
        ),
        child: Column(
          children: [
            for (final (index, child) in children.indexed) ...[
              if (index > 0) const Divider(indent: 50),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

/// One line that shows a setting and opens a place to change it.
class LinkRow extends StatelessWidget {
  const LinkRow({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.detail = '',
    this.problem,
  });

  final IconData icon;
  final String title;
  final String detail;

  /// Something the customer must fix, shown in red below the detail.
  final String? problem;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
          child: Row(
            children: [
              Icon(icon, size: 21, color: AppColors.mutedForeground),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LiveText(title, style: AppText.name),
                    if (detail.isNotEmpty)
                      LiveText(
                        detail,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.detail,
                      ),
                    if (problem != null)
                      Text(
                        problem!,
                        style: AppText.detail.copyWith(
                          color: AppColors.destructive,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: AppColors.mutedForeground,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
