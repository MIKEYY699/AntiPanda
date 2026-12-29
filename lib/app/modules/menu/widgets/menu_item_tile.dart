import 'package:flutter/material.dart' hide MenuController;

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_image.dart';
import '../../../data/models/menu_models.dart';
import '../controllers/menu_controller.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/app_card.dart';

/// Single menu row: item details on the left, image and add action on the right.
class MenuItemTile extends StatelessWidget {
  const MenuItemTile({super.key, required this.item, required this.controller});

  final MenuItemModel item;
  final MenuController controller;

  @override
  Widget build(BuildContext context) {
    final quantity = controller.quantityForItem(item.id);
    final closed = !controller.isOrderingOpen;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Opacity(
        opacity: item.isOut ? 0.62 : 1,
        child: CardShadow(
          radius: 18,
          child: Material(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: item.isOut
                  ? null
                  : () => controller.openItem(context, item),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Flexible(
                                child: Text(
                                  item.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    height: 1.25,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                    color: AppColors.foreground,
                                  ),
                                ),
                              ),
                              if (item.popular) ...[
                                const SizedBox(width: 6),
                                const _PopularPill(),
                              ],
                            ],
                          ),
                          if (item.description.trim().isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              item.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                height: 1.42,
                                fontWeight: FontWeight.w500,
                                color: AppColors.mutedForeground,
                              ),
                            ),
                          ],
                          if (_hasTags) ...[
                            const SizedBox(height: 7),
                            _tagRow(),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text(
                                money(item.effectivePrice),
                                style: TextStyle(
                                  fontSize: 14,
                                  height: 1.1,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                              if (item.hasPromo) ...[
                                const SizedBox(width: 6),
                                Text(
                                  money(item.price),
                                  style: TextStyle(
                                    fontSize: 11,
                                    height: 1.2,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.mutedForeground,
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                              ],
                              const Spacer(),
                              if (item.stockLabel != null)
                                Text(
                                  item.stockLabel!,
                                  style: TextStyle(
                                    fontSize: 11,
                                    height: 1.1,
                                    fontWeight: FontWeight.w800,
                                    color: item.isOut
                                        ? AppColors.mutedForeground
                                        : AppColors.destructive,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 100,
                      child: Column(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              AppImage(
                                url: item.image,
                                alt: item.alt,
                                width: 100,
                                height: 96,
                                borderRadius: BorderRadius.circular(14),
                                fallbackIcon: Icons.restaurant_menu_rounded,
                              ),
                              Positioned(
                                top: 6,
                                left: 6,
                                child: Pop(
                                  child: quantity == 0
                                      ? const SizedBox.shrink()
                                      : Container(
                                          key: const ValueKey('count'),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.inverse.withValues(
                                              alpha: 0.92,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.shopping_bag_rounded,
                                                size: 9,
                                                color: Colors.white,
                                              ),
                                              const SizedBox(width: 3),
                                              LiveText(
                                                '$quantity',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 11,
                                                  height: 1.1,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          SizedBox(
                            width: double.infinity,
                            height: 30,
                            child: Material(
                              color: item.isOut || closed
                                  ? AppColors.muted
                                  : AppColors.primaryFill,
                              borderRadius: BorderRadius.circular(9),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: item.isOut
                                    ? null
                                    : () => controller.openItem(context, item),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      closed
                                          ? Icons.lock_clock_rounded
                                          : item.hasModifiers
                                          ? Icons.tune_rounded
                                          : Icons.add_rounded,
                                      size: 13,
                                      color: item.isOut || closed
                                          ? AppColors.mutedForeground
                                          : Colors.white,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      item.isOut
                                          ? 'Sold out'
                                          : closed
                                          ? 'Closed'
                                          : item.hasModifiers
                                          ? 'Choose'
                                          : 'Add',
                                      style: TextStyle(
                                        fontSize: 11,
                                        height: 1.1,
                                        fontWeight: FontWeight.w800,
                                        color: item.isOut || closed
                                            ? AppColors.mutedForeground
                                            : Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool get _hasTags =>
      item.spiceLabel != null ||
      item.serves != null ||
      item.dietary.isNotEmpty ||
      item.allergens.isNotEmpty;

  Widget _tagRow() {
    final allergens = item.allergens.take(2).join(', ');
    return Wrap(
      spacing: 5,
      runSpacing: 4,
      children: [
        if (item.spiceLabel != null)
          _MetaTag(
            icon: Icons.local_fire_department_rounded,
            label: item.spiceLabel!,
            color: AppColors.warningText,
            background: AppColors.warningSoft,
          ),
        if (item.serves != null)
          _MetaTag(
            icon: Icons.people_alt_outlined,
            label: item.serves!,
            color: AppColors.mutedForeground,
            background: AppColors.muted,
          ),
        for (final diet in item.dietary.take(2))
          _MetaTag(
            label: diet,
            color: AppColors.success,
            background: AppColors.successSoft,
          ),
        if (allergens.isNotEmpty)
          _MetaTag(
            icon: Icons.info_outline_rounded,
            label: 'Contains $allergens',
            color: AppColors.mutedForeground,
            background: AppColors.muted,
          ),
      ],
    );
  }
}

class _PopularPill extends StatelessWidget {
  const _PopularPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.warningSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'Popular',
        style: TextStyle(
          fontSize: 11,
          height: 1.1,
          fontWeight: FontWeight.w800,
          color: AppColors.warningText,
        ),
      ),
    );
  }
}

class _MetaTag extends StatelessWidget {
  const _MetaTag({
    required this.label,
    required this.color,
    required this.background,
    this.icon,
  });

  final String label;
  final Color color;
  final Color background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 10, color: color),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                height: 1.15,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
