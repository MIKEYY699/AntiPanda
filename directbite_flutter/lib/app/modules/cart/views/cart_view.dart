import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../data/models/cart_models.dart';
import '../../../shared/widgets/app_footer.dart';
import '../../../shared/widgets/app_top_bar.dart';
import '../controllers/checkout_controller.dart';
import '../widgets/cart_address_card.dart';
import '../widgets/cart_line_tile.dart';
import '../widgets/coupon_box.dart';
import '../widgets/instructions_sheet.dart';
import '../widgets/order_summary_card.dart';
import '../widgets/payment_selector.dart';

class CartView extends StatelessWidget {
  const CartView({super.key});

  static const _maxWidth = 1100.0;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<CheckoutController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: const AppTopBar(
                  title: 'Your cart',
                  subtitle: 'Review your order, then place it',
                  showBrand: false,
                  showAddress: false,
                  showNotifications: false,
                  showCart: false,
                ),
              ),
            ),
            Expanded(
              child: Obx(() {
                if (!controller.hasItems) return _empty(controller);
                return _content(context, controller);
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _empty(CheckoutController controller) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Column(
            children: [
              const SizedBox(height: 16),
              EmptyState(
                icon: Icons.shopping_bag_outlined,
                title: 'Your cart is empty',
                message:
                    'Add a few dishes from the sample catalogue. Favourites, '
                    'recents and addresses are ready whenever you are.',
                actionLabel: 'Browse restaurants',
                onAction: controller.browseRestaurants,
              ),
              const SizedBox(height: 18),
              const AppFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, CheckoutController controller) {
    final lines = controller.cart.lines;
    final left = <Widget>[
      _RestaurantHeader(controller: controller),
      const SizedBox(height: 10),
      for (final line in lines)
        CartLineTile(
          line: line,
          controller: controller,
          onEditNote: () => _editNote(controller, line),
        ),
      const SizedBox(height: 2),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: controller.openRestaurantMenu,
          icon: const Icon(Icons.add_rounded, size: 17),
          label: const Text('Add more items'),
        ),
      ),
      const SizedBox(height: 16),
    ];

    final right = <Widget>[
      CartAddressCard(controller: controller),
      const SizedBox(height: 10),
      PaymentSelector(controller: controller),
      const SizedBox(height: 10),
      CouponBox(controller: controller),
      const SizedBox(height: 10),
      OrderSummaryCard(controller: controller),
    ];

    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >= 900) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: left,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: right,
                          ),
                        ),
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [...left, ...right],
                  );
                },
              ),
              const SizedBox(height: 8),
              const AppFooter(),
            ],
          ),
        ),
      ),
    );
  }

  void _editNote(CheckoutController controller, CartLine line) {
    Get.bottomSheet(
      InstructionsSheet(
        line: line,
        onSave: (value) {
          controller.updateInstructions(line, value);
          AppFeedback.success(
            value.isEmpty ? 'Kitchen note removed' : 'Kitchen note saved',
          );
        },
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
    );
  }

}

class _RestaurantHeader extends StatelessWidget {
  const _RestaurantHeader({required this.controller});

  final CheckoutController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final venue = controller.cart.restaurant.value;
      if (venue == null) return const SizedBox.shrink();

      return AppCard(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.storefront_rounded,
                    size: 21,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'YOUR ORDER FROM',
                        style: TextStyle(
                          fontSize: 8.5,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w800,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        venue.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          height: 1.2,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                          color: AppColors.foreground,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${venue.eta} · ${venue.feeLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Row(
              children: [
                TextButton.icon(
                  onPressed: controller.openRestaurantMenu,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 15),
                  label: const Text('Add items'),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => _confirmClear(context, controller),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: AppColors.destructive,
                    textStyle: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 15),
                  label: const Text('Clear cart'),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  void _confirmClear(BuildContext context, CheckoutController controller) {
    final name = controller.cart.restaurant.value?.name ?? 'this store';
    Get.defaultDialog(
      title: 'Clear this cart?',
      middleText: 'Remove every item from $name? This cannot be undone.',
      textCancel: 'Keep items',
      textConfirm: 'Clear cart',
      confirmTextColor: Colors.white,
      buttonColor: AppColors.destructive,
      radius: 18,
      titleStyle: const TextStyle(
        fontWeight: FontWeight.w800,
        color: AppColors.foreground,
      ),
      middleTextStyle: const TextStyle(
        color: AppColors.mutedForeground,
        height: 1.45,
      ),
      onConfirm: () {
        Get.back();
        controller.clearCart();
      },
    );
  }
}
