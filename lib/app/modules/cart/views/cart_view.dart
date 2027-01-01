import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_dialogs.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/app_sheets.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/link_row.dart';
import '../../../core/widgets/summary_row.dart';
import '../../../data/models/cart_models.dart';
import '../../../shared/widgets/app_top_bar.dart';
import '../controllers/checkout_controller.dart';
import '../widgets/cart_line_tile.dart';
import '../widgets/checkout_bar.dart';
import '../widgets/hungry_basket.dart';
import '../widgets/instructions_sheet.dart';
import '../widgets/payment_sheet.dart';
import '../widgets/promo_sheet.dart';
import '../../../core/widgets/motion.dart';

/// What is ordered, where it goes and what it costs. Each detail is one row
/// here and is changed in its own sheet.
class CartView extends StatelessWidget {
  const CartView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<CheckoutController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Obx(() {
          final hasItems = controller.hasItems;
          return Column(
            children: [
              AppTopBar(
                title: 'Cart',
                showFavorites: false,
                showNotifications: false,
                trailing: hasItems
                    ? TextButton(
                        onPressed: () => _confirmClear(controller),
                        child: const Text('Clear'),
                      )
                    : null,
              ),
              Expanded(
                child: FadeSwap(
                  fill: true,
                  child: hasItems
                      ? _CartContent(
                          key: const ValueKey('items'),
                          controller: controller,
                        )
                      : _EmptyCart(
                          key: const ValueKey('empty'),
                          controller: controller,
                        ),
                ),
              ),
              SlideOpen(
                child: hasItems ? CheckoutBar(controller: controller) : null,
              ),
            ],
          );
        }),
      ),
    );
  }

  void _confirmClear(CheckoutController controller) {
    final name = controller.cart.restaurant.value?.name ?? 'this store';
    AppDialogs.confirm(
      title: 'Clear this cart?',
      message: 'Remove every item from $name? This cannot be undone.',
      cancelLabel: 'Keep items',
      confirmLabel: 'Clear cart',
      buttonColor: AppColors.destructiveFill,
      onConfirm: controller.clearCart,
    );
  }
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart({super.key, required this.controller});

  final CheckoutController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _deliverTo(),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                24,
                16,
                24,
                MediaQuery.paddingOf(context).bottom + 16,
              ),
              child: Column(
                children: [
                  const HungryBasket(),
                  const SizedBox(height: 20),
                  Semantics(
                    header: true,
                    child: Text(
                      'Hungry?',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontSize: 30, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "You haven't added anything to your cart!",
                    textAlign: TextAlign.center,
                    style: AppText.name.copyWith(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: controller.browseRestaurants,
                    style: FilledButton.styleFrom(
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 15,
                      ),
                    ),
                    child: const Text('Browse'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Where an order would go. Tap it to change the address.
  Widget _deliverTo() => Obx(() {
    final address = controller.address;
    return InkWell(
      onTap: controller.openAddressSheet,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
        child: Text.rich(
          TextSpan(
            text: 'Deliver to: ',
            style: AppText.name.copyWith(fontWeight: FontWeight.w500),
            children: [
              TextSpan(
                text: address?.line ?? 'Add your address',
                style: AppText.name,
              ),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  });
}

class _CartContent extends StatelessWidget {
  const _CartContent({super.key, required this.controller});

  final CheckoutController controller;

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleLarge;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Obx(() {
            final venue = controller.cart.restaurant.value;
            final lines = controller.cart.lines;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (venue != null) ...[
                  Text(venue.name, style: titleStyle),
                  const SizedBox(height: 2),
                  Text('Delivery in ${venue.eta}', style: AppText.detail),
                ],
                LiveColumn(
                  children: [
                    for (final (index, line) in lines.indexed)
                      Column(
                        key: ValueKey(line.lineId),
                        children: [
                          if (index > 0) const Divider(),
                          CartLineTile(
                            line: line,
                            controller: controller,
                            onEditNote: () => _editNote(line),
                          ),
                        ],
                      ),
                  ],
                ),
                OutlinedButton.icon(
                  onPressed: controller.openRestaurantMenu,
                  icon: const Icon(Icons.add_rounded, size: 19),
                  label: const Text('Add more items'),
                ),
                const SizedBox(height: 28),
                Text('Delivery and payment', style: titleStyle),
                const SizedBox(height: 12),
                _details(),
                const SizedBox(height: 28),
                Text('Summary', style: titleStyle),
                const SizedBox(height: 12),
                ..._summary(),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _details() {
    final address = controller.address;
    final appState = controller.appState;
    final payment = controller.selectedPayment;
    final coupon = controller.appliedCoupon.value;
    final hasContact = appState.hasValidContact;
    return LinkGroup(
      children: [
        LinkRow(
          icon: Icons.location_on_outlined,
          title: address == null ? 'Delivery address' : address.label,
          detail: address == null
              ? 'Add where to deliver'
              : [
                  address.fullLine,
                  if (address.note.trim().isNotEmpty) address.note.trim(),
                ].join(' · '),
          problem: controller.addressProblem,
          onTap: controller.openAddressSheet,
        ),
        LinkRow(
          icon: Icons.person_outline_rounded,
          title: hasContact
              ? appState.customerName.value.trim()
              : 'Contact details',
          detail: hasContact
              ? appState.customerPhone.value.trim()
              : 'Add your name and phone number',
          onTap: controller.openContactSheet,
        ),
        LinkRow(
          icon: Icons.payments_outlined,
          title: payment?.label ?? 'Payment',
          detail: payment == null ? 'Choose how to pay' : payment.detail,
          onTap: () => AppSheets.show(PaymentSheet(controller: controller)),
        ),
        LinkRow(
          icon: Icons.local_offer_outlined,
          title: coupon == null ? 'Promo code' : coupon.code,
          detail: coupon == null ? 'Add a code' : coupon.description,
          onTap: () => AppSheets.show(PromoSheet(controller: controller)),
        ),
      ],
    );
  }

  List<Widget> _summary() => [
    SummaryRow('Subtotal', money(controller.subtotal)),
    LiveColumn(
      reveal: false,
      children: [
        if (controller.discount > 0)
          SummaryRow(
            key: const ValueKey('discount'),
            'Discount',
            '- ${money(controller.discount)}',
            valueColor: AppColors.success,
          ),
      ],
    ),
    SummaryRow('Delivery', feeValueLabel(controller.delivery)),
    if (controller.taxPercent > 0)
      SummaryRow('GST (${controller.taxPercent}%)', money(controller.tax)),
    SummaryRow('Service fee', feeValueLabel(controller.serviceFee)),
    const Padding(
      padding: EdgeInsets.only(top: 4, bottom: 12),
      child: Divider(),
    ),
    SummaryRow(
      'Total',
      money(controller.total),
      labelStyle: AppText.name.copyWith(fontSize: 16),
      valueStyle: AppText.name.copyWith(fontSize: 16),
    ),
  ];

  void _editNote(CartLine line) {
    AppSheets.show(
      InstructionsSheet(
        line: line,
        onSave: (value) {
          controller.updateInstructions(line, value);
          AppFeedback.success(
            value.isEmpty ? 'Kitchen note removed' : 'Kitchen note saved',
          );
        },
      ),
    );
  }
}
