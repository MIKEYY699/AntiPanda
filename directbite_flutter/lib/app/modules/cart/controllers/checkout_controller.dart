import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/app_sheets.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/address.dart';
import '../../../data/models/cart_models.dart';
import '../../../data/models/order.dart';
import '../../../data/models/payment.dart';
import '../../../data/repositories/demo_repository.dart';
import '../../../routes/app_routes.dart';
import '../../../services/app_state_service.dart';
import '../../../services/cart_service.dart';
import '../../../services/order_service.dart';
import '../../../shared/sheets/address_sheet.dart';
import '../../shell/controllers/shell_controller.dart';

class CheckoutController extends GetxController {
  static const taxRate = 0.16;
  static const serviceFeeAmount = 35;

  final CartService cart = Get.find<CartService>();
  final AppStateService appState = Get.find<AppStateService>();
  final DemoRepository repo = Get.find<DemoRepository>();
  final OrderService orderService = Get.find<OrderService>();

  final Rxn<Coupon> appliedCoupon = Rxn<Coupon>();
  final RxnString paymentId = RxnString();
  final RxBool placing = false.obs;

  @override
  void onReady() {
    super.onReady();
    _selectDefaultPayment();
    ever(repo.ready, (isReady) {
      if (isReady == true && paymentId.value == null) {
        _selectDefaultPayment();
      }
    });
  }

  AddressModel? get address => appState.selectedAddress;
  List<PaymentMethod> get payments => repo.paymentMethods;

  PaymentMethod? get selectedPayment =>
      repo.paymentMethods.firstWhereOrNull(
        (method) => method.id == paymentId.value,
      ) ??
      repo.paymentMethods.firstOrNull;

  int get subtotal => cart.subtotal;
  int get discount => appliedCoupon.value?.discountFor(subtotal) ?? 0;
  int get taxableSubtotal {
    final value = subtotal - discount;
    return value < 0 ? 0 : value;
  }

  int get delivery => cart.deliveryFee;
  int get tax => (taxableSubtotal * taxRate).round();
  int get serviceFee => cart.isEmpty ? 0 : serviceFeeAmount;
  int get total {
    final value = taxableSubtotal + delivery + tax + serviceFee;
    return value < 0 ? 0 : value;
  }

  bool get hasItems => cart.isNotEmpty;
  bool get belowMinimum => cart.isNotEmpty && cart.subtotal < cart.minOrder;
  int get amountToMinimum {
    final value = cart.minOrder - cart.subtotal;
    return value < 0 ? 0 : value;
  }

  bool get outOfZone {
    final venue = cart.restaurant.value;
    final drop = address;
    if (venue == null || drop == null) return false;
    final area = drop.area.trim().toLowerCase();
    return !venue.zones.any(
      (zone) => area.startsWith(zone.trim().toLowerCase()),
    );
  }

  bool get paymentAvailable => selectedPayment?.available ?? false;

  String? get blockerMessage {
    if (!hasItems) return 'Your cart is empty.';
    final liveVenue = repo.byId(cart.restaurant.value?.id);
    if (liveVenue != null && !liveVenue.isOpen) {
      final opens = liveVenue.opensAt?.trim();
      return opens == null || opens.isEmpty
          ? '${liveVenue.name} is closed right now. Try again when it reopens.'
          : '${liveVenue.name} is closed right now and opens at $opens.';
    }
    if (address == null) return 'Add a delivery address first.';
    if (belowMinimum) {
      return 'Add ${money(amountToMinimum)} more to reach the '
          '${money(cart.minOrder)} minimum for ${cart.restaurant.value?.name ?? 'this store'}.';
    }
    if (outOfZone) {
      return '${cart.restaurant.value?.name ?? 'This restaurant'} does not '
          'deliver to ${address!.shortArea}. Change the address or pick another restaurant.';
    }
    if (selectedPayment == null) return 'Choose a payment method.';
    if (!paymentAvailable) {
      return selectedPayment!.unavailableReason ??
          'This payment method is not available right now.';
    }
    return null;
  }

  bool get canPlace => blockerMessage == null && !placing.value;

  bool get hasCoupon => appliedCoupon.value != null;

  String get couponDiscountLabel =>
      appliedCoupon.value == null ? '' : '- ${money(discount)}';

  void _selectDefaultPayment() {
    final preferred =
        repo.paymentMethods.firstWhereOrNull((method) => method.available) ??
        repo.paymentMethods.firstOrNull;
    paymentId.value = preferred?.id;
  }

  void selectPayment(String id) {
    final method = repo.paymentMethods.firstWhereOrNull(
      (item) => item.id == id,
    );
    if (method == null || !method.available) return;
    paymentId.value = id;
  }

  String? applyCoupon(String code) {
    final normalized = code.trim();
    if (normalized.isEmpty) return 'Enter a promo code.';
    final coupon = repo.couponByCode(normalized);
    if (coupon == null) return 'That promo code is not recognised.';
    if (subtotal < (coupon.minSpend ?? 0)) {
      final missing = (coupon.minSpend ?? 0) - subtotal;
      return 'Add ${money(missing)} more to use ${coupon.code}.';
    }
    appliedCoupon.value = coupon;
    AppFeedback.success('${coupon.code} applied. ${coupon.description}');
    return null;
  }

  void removeCoupon() {
    appliedCoupon.value = null;
  }

  void updateQuantity(CartLine line, int quantity) {
    cart.updateQuantity(line.lineId, quantity);
    if (cart.isEmpty) {
      appliedCoupon.value = null;
    }
  }

  void removeLine(CartLine line) {
    cart.removeLine(line.lineId);
    if (cart.isEmpty) appliedCoupon.value = null;
  }

  void updateInstructions(CartLine line, String instructions) {
    cart.updateInstructions(line.lineId, instructions);
  }

  void openAddressSheet() => AppSheets.show(const AddressSheet());

  void openRestaurantMenu() {
    final venue = cart.restaurant.value;
    if (venue == null) return;
    Get.toNamed(AppRoutes.menuOf(venue.slug));
  }

  void browseRestaurants() {
    Get.find<ShellController>().changeTab(ShellController.browseTab);
  }

  void goToMenuTab() {
    Get.find<ShellController>().changeTab(ShellController.browseTab);
  }

  void clearCart() {
    cart.clear();
    appliedCoupon.value = null;
    AppFeedback.info('Cart cleared');
  }

  void placeOrder() {
    if (!canPlace) {
      final message = blockerMessage;
      if (message != null) AppFeedback.error(message);
      return;
    }

    final venue = cart.restaurant.value;
    final drop = address;
    final payment = selectedPayment;
    if (venue == null || drop == null || payment == null) return;

    placing.value = true;
    final now = DateTime.now();
    final order = OrderRecord(
      reference: orderReference(now),
      placedAt: now,
      restaurantName: venue.name,
      restaurantSlug: venue.slug,
      items: cart.lines
          .map(
            (line) => OrderItemRecord(
              name: line.name,
              quantity: line.quantity,
              total: line.total,
              summary: line.modifiersText,
            ),
          )
          .toList(growable: false),
      subtotal: subtotal,
      discount: discount,
      delivery: delivery,
      tax: tax,
      serviceFee: serviceFee,
      total: total,
      payment: payment.label,
      addressLabel: drop.label,
      addressLine: drop.fullLine,
      couponCode: appliedCoupon.value?.code,
    );

    orderService.save(order);
    cart.clear();
    appliedCoupon.value = null;
    placing.value = false;

    _showOrderPlaced(order);
  }

  void _showOrderPlaced(OrderRecord order) {
    Get.dialog(
      _OrderPlacedDialog(order: order),
      barrierDismissible: true,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 220),
    );
    Future<void>.delayed(const Duration(milliseconds: 2600), () {
      if (Get.isDialogOpen == true) Get.back();
    });
  }
}

class _OrderPlacedDialog extends StatelessWidget {
  const _OrderPlacedDialog({required this.order});
  final OrderRecord order;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(28),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 30,
                  offset: Offset(0, 16),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.successSoft,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFBFE3CC),
                      width: 2,
                    ),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: AppColors.success,
                    size: 38,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Order placed!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: AppColors.foreground,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your order from ${order.restaurantName} has been saved.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    fontWeight: FontWeight.w500,
                    color: AppColors.mutedForeground,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.muted,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Total paid',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.mutedForeground,
                          ),
                        ),
                      ),
                      Text(
                        money(order.total),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Ref: ${order.reference}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
