import 'package:get/get.dart';

import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/app_sheets.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/address.dart';
import '../../../data/models/cart_models.dart';
import '../../../data/models/order.dart';
import '../../../data/models/payment.dart';
import '../../../data/repositories/demo_repository.dart';
import '../../../services/app_state_service.dart';
import '../../../services/cart_service.dart';
import '../../../services/order_service.dart';
import '../../../shared/sheets/address_sheet.dart';
import '../../../routes/app_routes.dart';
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
  String? _pendingReference;
  Worker? _menuWorker;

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

  @override
  void onInit() {
    super.onInit();
    _menuWorker = ever(repo.revision, (_) => _syncWithMenu());
    _syncWithMenu();
  }

  @override
  void onClose() {
    _menuWorker?.dispose();
    super.onClose();
  }

  /// Applies the live prices and coupon rules to what is already in the cart.
  void _syncWithMenu() {
    final venue = repo.byId(cart.restaurant.value?.id);
    if (venue == null) return;
    cart.syncWithMenu(venue, repo.menuFor(venue.id).items);
    final coupon = appliedCoupon.value;
    if (coupon != null) appliedCoupon.value = repo.couponByCode(coupon.code);
    revalidateCoupon();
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
    if (repo.ready.value) {
      if (liveVenue == null) {
        return '${cart.restaurant.value?.name ?? 'This restaurant'} is not taking orders right now.';
      }
      final menuItems = repo.menuFor(liveVenue.id).items;
      for (final line in cart.lines) {
        final item = menuItems.firstWhereOrNull(
          (item) => item.id == line.itemId,
        );
        final problem = line.problemWith(item);
        if (problem != null) return '$problem Remove it to continue.';
        final left = line.stockLimit;
        if (left != null && cart.quantityForItem(line.itemId) > left) {
          return 'Only $left of ${line.name} left. Lower the quantity to continue.';
        }
      }
    }
    if (liveVenue != null && !liveVenue.isOpen) {
      final opens = liveVenue.opensAt?.trim();
      return opens == null || opens.isEmpty
          ? '${liveVenue.name} is closed right now. Try again when it reopens.'
          : '${liveVenue.name} is closed right now and opens at $opens.';
    }
    if (address == null) return 'Add a delivery address first.';
    if (!appState.hasValidContact) {
      return 'Enter a valid name and phone number for the restaurant.';
    }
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

  List<Coupon> get availableCoupons {
    final restaurantId = cart.restaurant.value?.id;
    return repo.coupons
        .where(
          (coupon) =>
              coupon.restaurantId == null ||
              coupon.restaurantId == restaurantId,
        )
        .toList(growable: false);
  }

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
    final restaurantId = cart.restaurant.value?.id;
    if (coupon.restaurantId != null && coupon.restaurantId != restaurantId) {
      return 'That promo code is not valid for ${cart.restaurant.value?.name ?? 'this restaurant'}.';
    }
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
    revalidateCoupon();
    if (cart.isEmpty) {
      appliedCoupon.value = null;
    }
  }

  void removeLine(CartLine line) {
    cart.removeLine(line.lineId);
    revalidateCoupon();
    if (cart.isEmpty) appliedCoupon.value = null;
  }

  void revalidateCoupon() {
    final coupon = appliedCoupon.value;
    if (coupon == null) return;
    final restaurantId = cart.restaurant.value?.id;
    if (coupon.restaurantId != null && coupon.restaurantId != restaurantId ||
        subtotal < (coupon.minSpend ?? 0)) {
      appliedCoupon.value = null;
    }
  }

  void updateInstructions(CartLine line, String instructions) {
    cart.updateInstructions(line.lineId, instructions);
  }

  void openAddressSheet() => AppSheets.show(const AddressSheet());

  void openRestaurantMenu() {
    // Take the user to the Browse (menu) section to add more items.
    browseRestaurants();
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

  Future<void> placeOrder() async {
    revalidateCoupon();
    if (!canPlace) {
      final message = blockerMessage;
      if (message != null) AppFeedback.error(message);
      return;
    }

    placing.value = true;
    try {
      // Check the live menu first, so nobody pays an old price.
      final shownTotal = total;
      await repo.load(force: true);
      _syncWithMenu();
      final problem = blockerMessage;
      if (problem != null) {
        AppFeedback.error(problem);
        return;
      }
      if (total != shownTotal) {
        AppFeedback.error(
          'The price changed from ${money(shownTotal)} to ${money(total)}. '
          'Check your cart, then place the order again.',
        );
        return;
      }

      final venue = cart.restaurant.value;
      final drop = address;
      final payment = selectedPayment;
      if (venue == null || drop == null || payment == null) return;

      final now = DateTime.now();
      final reference = _pendingReference ?? orderReference(now);
      _pendingReference = reference;
      String? serverOrderId;

      try {
        if (orderService.usesSupabase) {
          final placed = await orderService.placeRemoteOrder(
            reference: reference,
            restaurantId: venue.id,
            customerName: appState.customerName.value.trim(),
            customerPhone: appState.customerPhone.value.trim(),
            paymentMethod: payment.label,
            deliveryAddress: drop.lineForRestaurant,
            couponCode: appliedCoupon.value?.code,
            subtotal: subtotal,
            discount: discount,
            deliveryFee: delivery,
            tax: tax,
            serviceFee: serviceFee,
            total: total,
            items: cart.lines
                .map(
                  (line) => {
                    'menu_item_id': line.itemId,
                    'name': line.name,
                    'quantity': line.quantity,
                    'instructions': line.instructions,
                    'modifiers': line.modifiers
                        .map(
                          (modifier) => {
                            'id': modifier.id.isEmpty
                                ? modifier.optionLabel
                                : modifier.id,
                            'label': modifier.optionLabel,
                            'price': modifier.price,
                          },
                        )
                        .toList(),
                    'line_total': line.total,
                  },
                )
                .toList(growable: false),
          );
          serverOrderId = placed.orderId;
        }
      } catch (error) {
        final message = error
            .toString()
            .replaceFirst(RegExp(r'^Exception:\s*'), '')
            .trim();
        AppFeedback.error(
          message.isEmpty
              ? 'Could not place the order. Please try again.'
              : 'Could not place the order: $message',
        );
        return;
      }

      final order = OrderRecord(
        reference: reference,
        serverOrderId: serverOrderId,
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
        etaMin: venue.etaMin,
        etaMax: venue.etaMax,
        couponCode: appliedCoupon.value?.code,
        status: 'placed',
      );

      Object? localError;
      try {
        orderService.save(order);
      } catch (error) {
        localError = error;
      }
      try {
        cart.clear();
      } catch (error) {
        localError ??= error;
      }
      appliedCoupon.value = null;
      _pendingReference = null;

      try {
        Get.toNamed(AppRoutes.orderSuccess, arguments: order);
      } catch (error) {
        AppFeedback.error(
          'Order placed. Find it in My Orders. Reference: $reference. '
          'Could not open the receipt: $error',
        );
        return;
      }
      if (localError != null) {
        AppFeedback.error(
          'Order placed. Find it in My Orders. Reference: $reference. '
          'Could not update local checkout data: $localError',
        );
      }
    } finally {
      placing.value = false;
    }
  }
}
