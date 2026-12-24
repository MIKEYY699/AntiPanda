import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../controllers/checkout_controller.dart';

class CouponBox extends StatefulWidget {
  const CouponBox({super.key, required this.controller});

  final CheckoutController controller;

  @override
  State<CouponBox> createState() => _CouponBoxState();
}

class _CouponBoxState extends State<CouponBox> {
  final TextEditingController _codeController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String? _error;

  @override
  void dispose() {
    _codeController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _apply() {
    final message = widget.controller.applyCoupon(_codeController.text);
    if (message != null) {
      setState(() => _error = message);
      return;
    }
    _codeController.clear();
    _focusNode.unfocus();
    setState(() => _error = null);
  }

  void _remove() {
    widget.controller.removeCoupon();
    _codeController.clear();
    setState(() => _error = null);
    AppFeedback.info('Promo code removed');
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final applied = widget.controller.appliedCoupon.value;
      final subtotal = widget.controller.subtotal;
      final minimum = applied?.minSpend;
      final belowMinimum =
          applied != null && minimum != null && subtotal < minimum;

      return AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.local_offer_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Promo code',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.foreground,
                    ),
                  ),
                ),
                Text(
                  'Optional',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppColors.mutedForeground,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (applied != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.successSoft,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            applied.code,
                            style: const TextStyle(
                              fontSize: 12.5,
                              letterSpacing: 0.4,
                              fontWeight: FontWeight.w800,
                              color: AppColors.success,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            applied.description,
                            style: const TextStyle(
                              fontSize: 10.5,
                              height: 1.4,
                              fontWeight: FontWeight.w600,
                              color: AppColors.mutedForeground,
                            ),
                          ),
                          if (widget.controller.discount > 0) ...[
                            const SizedBox(height: 4),
                            Text(
                              'You save ${money(widget.controller.discount)} on this order.',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.success,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _remove,
                      tooltip: 'Remove promo code',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 17,
                        color: AppColors.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              if (belowMinimum) ...[
                const SizedBox(height: 7),
                Text(
                  'Add ${money(minimum - subtotal)} more to activate ${applied.code}.',
                  style: const TextStyle(
                    fontSize: 10.5,
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                    color: AppColors.destructive,
                  ),
                ),
              ],
            ] else ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _codeController,
                      focusNode: _focusNode,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.done,
                      onChanged: (_) {
                        if (_error != null) setState(() => _error = null);
                      },
                      onSubmitted: (_) => _apply(),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                      decoration: InputDecoration(
                        hintText: 'e.g. SMASH300',
                        errorText: _error,
                        errorMaxLines: 2,
                        prefixIcon: const Icon(
                          Icons.confirmation_number_outlined,
                          size: 19,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: _apply,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      child: const Text('Apply'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (widget.controller.availableCoupons.isNotEmpty) ...[
                const SizedBox(height: 4),
                const Text(
                  'Available for this order',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.mutedForeground,
                  ),
                ),
                const SizedBox(height: 6),
                for (final coupon in widget.controller.availableCoupons) ...[
                  Builder(
                    builder: (context) {
                      final minimum = coupon.minSpend ?? 0;
                      final eligible = subtotal >= minimum;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 7),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: eligible
                              ? AppColors.primarySoft
                              : AppColors.muted,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: eligible
                                ? AppColors.primary.withValues(alpha: 0.25)
                                : AppColors.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    coupon.code,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      letterSpacing: 0.4,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.foreground,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    coupon.description,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.mutedForeground,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: eligible
                                  ? () {
                                      final message = widget.controller
                                          .applyCoupon(coupon.code);
                                      if (message != null) {
                                        setState(() => _error = message);
                                      } else {
                                        setState(() => _error = null);
                                      }
                                    }
                                  : null,
                              child: Text(
                                eligible
                                    ? 'Use'
                                    : 'Add ${money(minimum - subtotal)}',
                                style: const TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ],
            ],
          ],
        ),
      );
    });
  }
}
