import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Looks like a search box and opens the real one in Browse.
class HomeSearchButton extends StatelessWidget {
  const HomeSearchButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: AppColors.border),
    );
    return Semantics(
      button: true,
      child: Material(
        color: AppColors.card,
        shape: shape,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Icon(
                  Icons.search_rounded,
                  size: 22,
                  color: AppColors.mutedForeground,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Search restaurants or dishes',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      height: 1.3,
                      fontWeight: FontWeight.w500,
                      color: AppColors.mutedForeground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
