import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/quantity_stepper.dart';
import '../../../data/models/cart_models.dart';
import '../controllers/checkout_controller.dart';
import '../../../core/widgets/motion.dart';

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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppImage(
            url: line.image,
            alt: line.alt,
            width: 64,
            height: 64,
            borderRadius: BorderRadius.circular(14),
            fallbackIcon: Icons.restaurant_menu_rounded,
          ),
          const SizedBox(width: 14),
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
                        style: AppText.name,
                      ),
                    ),
                    const SizedBox(width: 10),
                    LiveText(money(line.total), style: AppText.name),
                  ],
                ),
                if (line.modifiersText.isNotEmpty)
                  Text(line.modifiersText, style: AppText.detail),
                if (line.hasInstructions)
                  Text('Note: ${line.instructions}', style: AppText.detail),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: onEditNote,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.mutedForeground,
                            padding: const EdgeInsets.only(right: 12),
                            alignment: Alignment.centerLeft,
                          ),
                          child: Text(
                            line.hasInstructions ? 'Edit note' : 'Add note',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                    QuantityStepper(
                      value: line.quantity,
                      max: controller.cart.maxQuantityFor(line),
                      onChanged: (value) =>
                          controller.updateQuantity(line, value),
                      onRemove: () => controller.removeLine(line),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
