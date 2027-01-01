import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/app_sheets.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/address.dart';
import '../../../data/models/cart_models.dart';
import '../../../data/models/order.dart';
import '../../../data/models/payment.dart';
import '../../../data/models/restaurant.dart';
import '../../../data/repositories/demo_repository.dart';
import '../../../services/app_state_service.dart';
import '../../../services/cart_service.dart';
import '../../../services/order_service.dart';
import '../../../services/service_area.dart';
import '../../../shared/sheets/add_address_sheet.dart';
import '../../../shared/sheets/address_sheet.dart';
import '../../../shared/sheets/contact_sheet.dart';
import '../../../routes/app_routes.dart';
import '../../orders/controllers/orders_controller.dart';
import '../../shell/controllers/shell_controller.dart';

/// What the customer can do about a [CheckoutBlocker].
enum CheckoutFix { none, addAddress, markAddress, contact, moreItems }

class CheckoutBlocker {
  const CheckoutBlocker(this.message, [this.fix = CheckoutFix.none]);

  final String message;
  final CheckoutFix fix;
}

class CheckoutController extends GetxController {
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

  /// Codes the server refused because this customer already used them.
  final RxSet<String> _refusedCoupons = <String>{}.obs;

  @override
  void onReady() {
    super.onReady();
    ServiceArea.load();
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
  int get taxPercent =>
      cart.restaurant.value?.taxPercent ?? Restaurant.defaultTaxPercent;
  int get tax => (taxableSubtotal * taxPercent / 100).round();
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

  /// Why the address cannot be delivered to, if so.
  String? get addressProblem {
    final drop = address;
    if (drop == null) return null;
    final area = ServiceArea.current.value;
    final place = drop.place;
    if (place == null) return 'Mark this address on the map.';
    if (area.contains(place)) return null;
    return 'This address is outside ${area.name}.';
  }

  bool get paymentAvailable => selectedPayment?.available ?? false;

  String? get blockerMessage => blocker?.message;

  /// The first thing that stops the order, and what would fix it.
  CheckoutBlocker? get blocker {
    if (!hasItems) return const CheckoutBlocker('Your cart is empty.');
    final liveVenue = repo.byId(cart.restaurant.value?.id);
    if (repo.ready.value) {
      if (liveVenue == null) {
        return CheckoutBlocker(
          '${cart.restaurant.value?.name ?? 'This restaurant'} is not taking orders right now.',
        );
      }
      final menuItems = repo.menuFor(liveVenue.id).items;
      for (final line in cart.lines) {
        final item = menuItems.firstWhereOrNull(
          (item) => item.id == line.itemId,
        );
        final problem = line.problemWith(item);
        if (problem != null) {
          return CheckoutBlocker('$problem Remove it to continue.');
        }
        final left = line.stockLimit;
        if (left != null && cart.quantityForItem(line.itemId) > left) {
          return CheckoutBlocker(
            'Only $left of ${line.name} left. Lower the quantity to continue.',
          );
        }
      }
    }
    if (liveVenue != null && !liveVenue.isOpen) {
      final opens = liveVenue.opensAt?.trim();
      return CheckoutBlocker(
        opens == null || opens.isEmpty
            ? '${liveVenue.name} is closed right now. Try again when it reopens.'
            : '${liveVenue.name} is closed right now and opens at $opens.',
      );
    }
    if (address == null) {
      return const CheckoutBlocker(
        'Add a delivery address first.',
        CheckoutFix.addAddress,
      );
    }
    final problem = addressProblem;
    if (problem != null) {
      return CheckoutBlocker(problem, CheckoutFix.markAddress);
    }
    if (!appState.hasValidContact) {
      return const CheckoutBlocker(
        'Enter a valid name and phone number for the restaurant.',
        CheckoutFix.contact,
      );
    }
    if (belowMinimum) {
      return CheckoutBlocker(
        'Add ${money(amountToMinimum)} more to reach the '
        '${money(cart.minOrder)} minimum for ${cart.restaurant.value?.name ?? 'this store'}.',
        CheckoutFix.moreItems,
      );
    }
    if (selectedPayment == null) {
      return const CheckoutBlocker('Choose a payment method.');
    }
    if (!paymentAvailable) {
      return CheckoutBlocker(
        selectedPayment!.unavailableReason ??
            'This payment method is not available right now.',
      );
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
              (coupon.restaurantId == null ||
                  coupon.restaurantId == restaurantId) &&
              !isUsedUp(coupon.code),
        )
        .toList(growable: false);
  }

  /// Whether this customer has used [code] as often as it allows. Cancelled
  /// orders do not count, unless the server says they do.
  bool isUsedUp(String? code) {
    final coupon = repo.couponByCode(code?.trim() ?? '');
    if (coupon == null) return false;
    if (_refusedCoupons.contains(_refusalKey(coupon.code))) return true;
    final limit = coupon.maxUsesPerCustomer;
    if (limit == null) return false;
    final orders = Get.isRegistered<OrdersController>()
        ? Get.find<OrdersController>().orders
        : orderService.orders;
    final uses = orders.where(
      (order) =>
          order.status != 'cancelled' &&
          order.couponCode?.toUpperCase() == coupon.code.toUpperCase(),
    );
    return uses.length >= limit;
  }

  /// Another account on this phone may still use the code.
  String _refusalKey(String code) {
    String? userId;
    try {
      userId = Supabase.instance.client.auth.currentUser?.id;
    } catch (_) {
      // Supabase is not configured.
    }
    return '$userId/${code.toUpperCase()}';
  }

  /// Takes the code off this order after the server refused it.
  void _dropRefusedCoupon(String code) {
    _refusedCoupons.add(_refusalKey(code));
    removeCoupon();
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

  /// Uses [code] on this order, or returns why it cannot be used.
  String? applyCoupon(String code) {
    final normalized = code.trim();
    if (normalized.isEmpty) return 'Enter a promo code.';
    final coupon = repo.couponByCode(normalized);
    if (coupon == null) return 'That promo code is not recognised.';
    if (isUsedUp(coupon.code)) return 'You have already used ${coupon.code}.';
    final restaurantId = cart.restaurant.value?.id;
    if (coupon.restaurantId != null && coupon.restaurantId != restaurantId) {
      return 'That promo code is not valid for ${cart.restaurant.value?.name ?? 'this restaurant'}.';
    }
    if (subtotal < (coupon.minSpend ?? 0)) {
      final missing = (coupon.minSpend ?? 0) - subtotal;
      return 'Add ${money(missing)} more to use ${coupon.code}.';
    }
    appliedCoupon.value = coupon;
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
    if (isUsedUp(coupon.code) ||
        coupon.restaurantId != null && coupon.restaurantId != restaurantId ||
        subtotal < (coupon.minSpend ?? 0)) {
      appliedCoupon.value = null;
    }
  }

  void updateInstructions(CartLine line, String instructions) {
    cart.updateInstructions(line.lineId, instructions);
  }

  void openAddressSheet() => AppSheets.show(const AddressSheet());

  void markAddress() => AppSheets.show(AddAddressSheet(address: address));

  void openContactSheet() => AppSheets.show(const ContactSheet());

  /// Back to the menu this order comes from.
  void openRestaurantMenu() {
    final venue = cart.restaurant.value;
    if (venue == null) return browseRestaurants();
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

  String _couponRemoved(String code) => isUsedUp(code)
      ? 'You have already used $code, so it was removed. Check the new total, '
            'then place the order again.'
      : '$code can no longer be used, so it was removed. Check the new total, '
            'then place the order again.';

  Future<void> placeOrder() async {
    final shownTotal = total;
    final shownCoupon = appliedCoupon.value?.code;
    revalidateCoupon();
    if (!canPlace) {
      final message = blockerMessage;
      if (message != null) AppFeedback.error(message);
      return;
    }

    placing.value = true;
    try {
      // Check the live menu first, so nobody pays an old price.
      await repo.load(force: true);
      _syncWithMenu();
      final problem = blockerMessage;
      if (problem != null) {
        AppFeedback.error(problem);
        return;
      }
      if (shownCoupon != null && appliedCoupon.value == null) {
        AppFeedback.error(_couponRemoved(shownCoupon));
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
            place: drop.place!,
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
        final code = appliedCoupon.value?.code;
        if (code != null &&
            error is PostgrestException &&
            error.message.toLowerCase().contains('already used')) {
          _dropRefusedCoupon(code);
          AppFeedback.error(_couponRemoved(code));
          return;
        }
        // The server's own sentence, without the technical parts around it.
        final message = (error is PostgrestException ? error.message : '$error')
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
