import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/quantity_stepper.dart';
import '../../../data/models/cart_models.dart';
import '../controllers/checkout_controller.dart';

class CartLineTile extends StatelessWidget {
  const CartLineTile({
    super.key,
    required this.line,
    required this.controller,
    required this.onEditNote,
  });

  final CartLine line;
  final CheckoutController controller;
  final VoidCallback onEditNote;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppImage(
            url: line.image,
            alt: line.alt,
            width: 68,
            height: 68,
            borderRadius: BorderRadius.circular(12),
            fallbackIcon: Icons.restaurant_menu_rounded,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        line.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.25,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.1,
                          color: AppColors.foreground,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    SizedBox(
                      width: 28,
                      height: 28,
                      child: IconButton(
                        onPressed: () => controller.removeLine(line),
                        tooltip: 'Remove item',
                        padding: EdgeInsets.zero,
                        iconSize: 17,
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                    ),
                  ],
                ),
                if (line.modifiersText.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    line.modifiersText,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mutedForeground,
                    ),
                  ),
                ],
                if (line.hasInstructions) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Note: ${line.instructions}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                // The price moves to its own line when space runs out.
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          QuantityStepper(
                            value: line.quantity,
                            compact: true,
                            min: 1,
                            max: controller.cart.maxQuantityFor(line),
                            onChanged: (value) =>
                                controller.updateQuantity(line, value),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: TextButton(
                              onPressed: onEditNote,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                textStyle: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              child: Text(
                                line.hasInstructions ? 'Edit note' : 'Add note',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        money(line.total),
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
