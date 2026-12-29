import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/formatters.dart';
import '../controllers/checkout_controller.dart';
import '../../../core/widgets/motion.dart';

/// Always visible at the bottom of the cart. The button does whatever is still
/// missing, and places the order once nothing is.
class CheckoutBar extends StatelessWidget {
  const CheckoutBar({super.key, required this.controller});

  final CheckoutController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final blocker = controller.blocker;
      final placing = controller.placing.value;
      final (label, action) = switch (blocker?.fix) {
        CheckoutFix.addAddress => (
          'Add delivery address',
          controller.openAddressSheet,
        ),
        CheckoutFix.markAddress => (
          'Mark address on the map',
          controller.markAddress,
        ),
        CheckoutFix.contact => (
          'Add contact details',
          controller.openContactSheet,
        ),
        CheckoutFix.moreItems => (
          'Add more items',
          controller.openRestaurantMenu,
        ),
        CheckoutFix.none => ('Place order', null),
        null => (
          'Place order · ${money(controller.total)}',
          controller.placeOrder,
        ),
      };
      // These buttons already say what is missing.
      final explained =
          blocker?.fix == CheckoutFix.addAddress ||
          blocker?.fix == CheckoutFix.contact;

      return Container(
        decoration: BoxDecoration(
          color: AppColors.background,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        padding: EdgeInsets.fromLTRB(
          16,
          10,
          16,
          // Stay above the floating navigation bar.
          MediaQuery.paddingOf(context).bottom + 10,
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SlideOpen(
                  child: blocker == null || explained
                      ? null
                      : Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            blocker.message,
                            textAlign: TextAlign.center,
                            style: AppText.detail.copyWith(
                              color: AppColors.warning,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                ),
                FilledButton(
                  onPressed: placing ? null : action,
                  child: FadeSwap(
                    child: placing
                        ? const SizedBox(
                            key: ValueKey('placing'),
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            child: LiveText(label),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
