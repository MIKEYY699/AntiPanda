import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_dialogs.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/app_sheets.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../data/models/cart_models.dart';
import '../../../shared/widgets/app_footer.dart';
import '../../../shared/widgets/app_top_bar.dart';
import '../../../services/app_state_service.dart';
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
                    'Add a few dishes from a restaurant. Favourites, '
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
      _ContactCard(controller: controller),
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

class _ContactCard extends StatefulWidget {
  const _ContactCard({required this.controller});

  final CheckoutController controller;

  @override
  State<_ContactCard> createState() => _ContactCardState();
}

class _ContactCardState extends State<_ContactCard> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;

  @override
  void initState() {
    super.initState();
    final appState = Get.find<AppStateService>();
    _nameController = TextEditingController(text: appState.customerName.value);
    _phoneController = TextEditingController(
      text: appState.customerPhone.value,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = Get.find<AppStateService>();
    return Obx(() {
      final nameValid = appState.customerName.value.trim().length >= 2;
      final phoneValid =
          appState.customerPhone.value.replaceAll(RegExp(r'\D'), '').length >=
          10;
      return AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.person_outline_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Contact details',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.foreground,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              onChanged: (value) => appState.updateContact(name: value),
              decoration: InputDecoration(
                labelText: 'Full name',
                hintText: 'e.g. Ali Khan',
                errorText:
                    nameValid || appState.customerName.value.trim().isEmpty
                    ? null
                    : 'Enter your name',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              onChanged: (value) => appState.updateContact(phone: value),
              decoration: InputDecoration(
                labelText: 'Phone number',
                hintText: '03XX XXXXXXX',
                errorText:
                    phoneValid || appState.customerPhone.value.trim().isEmpty
                    ? null
                    : 'Enter a valid phone number',
              ),
            ),
          ],
        ),
      );
    });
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
                          fontSize: 11,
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
                          fontSize: 11,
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
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                runSpacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: controller.openRestaurantMenu,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 15),
                    label: const Text('Add items'),
                  ),
                  TextButton.icon(
                    onPressed: () => _confirmClear(controller),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      foregroundColor: AppColors.destructive,
                      textStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 15),
                    label: const Text('Clear cart'),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  void _confirmClear(CheckoutController controller) {
    final name = controller.cart.restaurant.value?.name ?? 'this store';
    AppDialogs.confirm(
      title: 'Clear this cart?',
      message: 'Remove every item from $name? This cannot be undone.',
      cancelLabel: 'Keep items',
      confirmLabel: 'Clear cart',
      buttonColor: AppColors.destructive,
      onConfirm: controller.clearCart,
    );
  }
}
