import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_sheet_scaffold.dart';
import '../controllers/checkout_controller.dart';

/// Type a promo code, or pick one that works for this order.
class PromoSheet extends StatefulWidget {
  const PromoSheet({super.key, required this.controller});

  final CheckoutController controller;

  @override
  State<PromoSheet> createState() => _PromoSheetState();
}

class _PromoSheetState extends State<PromoSheet> {
  final _code = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _apply(String code) {
    final problem = widget.controller.applyCoupon(code);
    if (problem == null) {
      Get.back<void>();
    } else {
      setState(() => _error = problem);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppSheetScaffold(
      title: 'Promo code',
      onClose: Get.back,
      bodyPadding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      body: Obx(() {
        final controller = widget.controller;
        final applied = controller.appliedCoupon.value;
        final subtotal = controller.subtotal;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _code,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                    onSubmitted: _apply,
                    decoration: InputDecoration(
                      hintText: 'Enter a code',
                      errorText: _error,
                      errorMaxLines: 3,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: () => _apply(_code.text),
                  child: const Text('Apply'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final coupon in controller.availableCoupons)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(coupon.code, style: AppText.name),
                          Text(coupon.description, style: AppText.detail),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (coupon.code == applied?.code)
                      TextButton(
                        onPressed: () {
                          controller.removeCoupon();
                          Get.back<void>();
                        },
                        child: const Text('Remove'),
                      )
                    else if (subtotal >= (coupon.minSpend ?? 0))
                      TextButton(
                        onPressed: () => _apply(coupon.code),
                        child: const Text('Use'),
                      )
                    else
                      Text(
                        'Add ${money(coupon.minSpend! - subtotal)}',
                        style: AppText.detail,
                      ),
                  ],
                ),
              ),
          ],
        );
      }),
    );
  }
}
