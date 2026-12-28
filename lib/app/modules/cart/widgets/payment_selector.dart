import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../data/models/payment.dart';
import '../controllers/checkout_controller.dart';

class PaymentSelector extends StatelessWidget {
  const PaymentSelector({super.key, required this.controller});

  final CheckoutController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final selected = controller.selectedPayment;
      return AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.credit_card_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Payment method',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.foreground,
                    ),
                  ),
                ),
                Text(
                  'At the door',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppColors.mutedForeground,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            const Text(
              'Nothing is charged online. You pay the restaurant when your order arrives.',
              style: TextStyle(
                fontSize: 10.5,
                height: 1.35,
                fontWeight: FontWeight.w500,
                color: AppColors.mutedForeground,
              ),
            ),
            const SizedBox(height: 11),
            if (controller.payments.isEmpty)
              const Text(
                'Payment methods are still loading.',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedForeground,
                ),
              )
            else
              for (final method in controller.payments) ...[
                _PaymentTile(
                  method: method,
                  selected: method.id == selected?.id,
                  onTap: method.available
                      ? () => controller.selectPayment(method.id)
                      : null,
                ),
                if (method != controller.payments.last)
                  const SizedBox(height: 7),
              ],
          ],
        ),
      );
    });
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  final PaymentMethod method;
  final bool selected;
  final VoidCallback? onTap;

  IconData get _icon => switch (method.type) {
    'card' => Icons.credit_card_rounded,
    'wallet' => Icons.account_balance_wallet_outlined,
    'bank' => Icons.account_balance_outlined,
    _ => Icons.payments_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final enabled = method.available;
    return Opacity(
      opacity: enabled ? 1 : 0.68,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(13),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? AppColors.primarySoft : AppColors.card,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
                width: selected ? 1.4 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.card : AppColors.muted,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    _icon,
                    size: 17,
                    color: selected
                        ? AppColors.primary
                        : AppColors.mutedForeground,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        method.label,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.25,
                          fontWeight: FontWeight.w800,
                          color: AppColors.foreground,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        method.detail,
                        style: const TextStyle(
                          fontSize: 10,
                          height: 1.35,
                          fontWeight: FontWeight.w500,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                      if (!enabled && method.unavailableReason != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          method.unavailableReason!,
                          style: const TextStyle(
                            fontSize: 9.5,
                            height: 1.35,
                            fontWeight: FontWeight.w700,
                            color: AppColors.destructive,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  enabled
                      ? selected
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded
                      : Icons.lock_outline_rounded,
                  size: 19,
                  color: selected
                      ? AppColors.primary
                      : AppColors.mutedForeground,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
