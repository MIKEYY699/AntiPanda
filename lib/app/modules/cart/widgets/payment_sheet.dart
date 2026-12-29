import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_sheet_scaffold.dart';
import '../controllers/checkout_controller.dart';

class PaymentSheet extends StatelessWidget {
  const PaymentSheet({super.key, required this.controller});

  final CheckoutController controller;

  @override
  Widget build(BuildContext context) {
    return AppSheetScaffold(
      title: 'Payment',
      subtitle: 'You pay when your order arrives. Nothing is charged online.',
      onClose: Get.back,
      bodyPadding: const EdgeInsets.fromLTRB(0, 4, 0, 16),
      body: Obx(() {
        final selected = controller.selectedPayment;
        // Methods that cannot be used are left out.
        final methods = controller.payments
            .where((method) => method.available)
            .toList();
        if (methods.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              'No payment method is available right now.',
              style: AppText.detail,
            ),
          );
        }
        return Column(
          children: [
            for (final method in methods)
              Semantics(
                selected: method.id == selected?.id,
                child: InkWell(
                  onTap: () {
                    controller.selectPayment(method.id);
                    Get.back<void>();
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(method.label, style: AppText.name),
                              Text(method.detail, style: AppText.detail),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Icon(
                          method.id == selected?.id
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          size: 22,
                          color: method.id == selected?.id
                              ? AppColors.primary
                              : AppColors.mutedForeground,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      }),
    );
  }
}
