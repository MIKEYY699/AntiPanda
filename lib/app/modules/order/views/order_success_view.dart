import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_dialogs.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/summary_row.dart';
import '../../../data/models/order.dart';
import '../../../routes/app_routes.dart';
import '../controllers/order_controller.dart';
import '../../../core/widgets/motion.dart';

class OrderSuccessView extends StatelessWidget {
  const OrderSuccessView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OrderController>();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) controller.goHome();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            tooltip: 'Back to home',
            onPressed: controller.goHome,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          title: Text(
            'Order details',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.foreground,
            ),
          ),
        ),
        body: SafeArea(
          child: Obx(() {
            final order = controller.order.value;
            if (order == null) return _missing(context, controller);
            return _content(context, controller, order);
          }),
        ),
      ),
    );
  }

  Widget _missing(BuildContext context, OrderController controller) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: EmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'No order to show',
            message:
                'This screen opens after you place an order. '
                'Browse the menu and place one to see the receipt here.',
            actionLabel: 'Browse restaurants',
            onAction: controller.browseRestaurants,
          ),
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    OrderController controller,
    OrderRecord order,
  ) {
    final placed = DateFormat('EEE, d MMM · h:mm a').format(order.placedAt);
    final cancelled = controller.status.value == 'cancelled';

    return Align(
      alignment: Alignment.topCenter,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: revealAll([
              _hero(context, order, placed, cancelled),
              const SizedBox(height: 14),
              _statusCard(controller, order),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 700;
                  final details = _detailsCard(order);
                  final items = _itemsCard(order);
                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: details),
                        const SizedBox(width: 12),
                        Expanded(child: items),
                      ],
                    );
                  }
                  return Column(
                    children: [details, const SizedBox(height: 12), items],
                  );
                },
              ),
              const SizedBox(height: 12),
              _totalsCard(order),
              const SizedBox(height: 14),
              _actions(controller, order),
              const SizedBox(height: 16),
              Text(
                'The restaurant receives this order and updates its status in the owner app.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedForeground,
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _hero(
    BuildContext context,
    OrderRecord order,
    String placed,
    bool cancelled,
  ) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 22),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.confirmedStart, AppColors.confirmedEnd],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
            ),
            child: Column(
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.4, end: 1),
                  duration: Motion.of(
                    context,
                    const Duration(milliseconds: 900),
                  ),
                  curve: Curves.elasticOut,
                  builder: (_, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(
                      color: cancelled
                          ? AppColors.destructiveFill
                          : AppColors.successFill,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color:
                              (cancelled
                                      ? AppColors.destructive
                                      : AppColors.success)
                                  .withValues(alpha: 0.28),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Icon(
                      cancelled ? Icons.close_rounded : Icons.check_rounded,
                      color: Colors.white,
                      size: 38,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.card.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    cancelled ? 'ORDER CANCELLED' : 'ORDER CONFIRMED',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                      color: cancelled
                          ? AppColors.destructive
                          : AppColors.success,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  cancelled
                      ? 'Your order is cancelled.'
                      : 'Your order is placed!',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontSize: 26, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  cancelled
                      ? 'The order to ${order.restaurantName} has been cancelled.'
                      : 'Sent to ${order.restaurantName}. Keep this receipt for reference.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: Column(
              children: [
                _MetaPill(label: 'Reference', value: order.reference),
                const SizedBox(height: 8),
                _MetaPill(label: 'Placed', value: placed),
                const SizedBox(height: 8),
                _MetaPill(
                  label: 'Total',
                  value: money(order.total),
                  emphasize: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusCard(OrderController controller, OrderRecord order) {
    return Obx(() {
      final status = controller.status.value;
      final cancelled = status == 'cancelled';
      const statusIndex = <String, int>{
        'placed': 1,
        'confirmed': 2,
        'preparing': 3,
        'on_the_way': 4,
        'delivered': 5,
      };
      final current = cancelled ? -1 : (statusIndex[status] ?? 1);
      const steps = <({String label, IconData icon})>[
        (label: 'Order sent', icon: Icons.check_circle_outline_rounded),
        (label: 'Restaurant accepted', icon: Icons.schedule_rounded),
        (label: 'Preparing', icon: Icons.restaurant_rounded),
        (label: 'Out for delivery', icon: Icons.delivery_dining_rounded),
        (label: 'Delivered', icon: Icons.home_rounded),
      ];

      return AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle(Icons.route_rounded, 'Order progress'),
            if (cancelled) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.destructive.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'This order is cancelled.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.destructive,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            for (var i = 0; i < steps.length; i++) ...[
              Row(
                children: [
                  AnimatedContainer(
                    duration: Motion.slow,
                    curve: Motion.curve,
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: i < current
                          ? AppColors.successFill
                          : i == current
                          ? AppColors.primaryFill
                          : AppColors.muted,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      steps[i].icon,
                      size: 16,
                      color: i < current || i == current
                          ? Colors.white
                          : AppColors.mutedForeground,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      steps[i].label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: i <= current
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: i <= current
                            ? AppColors.foreground
                            : AppColors.mutedForeground,
                      ),
                    ),
                  ),
                ],
              ),
              if (i != steps.length - 1)
                AnimatedContainer(
                  duration: Motion.slow,
                  curve: Motion.curve,
                  width: 2,
                  height: 14,
                  margin: const EdgeInsets.only(left: 16),
                  color: i < current ? AppColors.success : AppColors.border,
                ),
            ],
            const SizedBox(height: 12),
            Text(
              controller.trackingAvailable
                  ? 'This page updates live when the restaurant changes the order status.'
                  : 'Live tracking is unavailable for this order.',
              style: TextStyle(
                fontSize: 11,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: AppColors.mutedForeground,
              ),
            ),
            if (status == 'placed' && controller.trackingAvailable) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: controller.cancelling.value
                    ? null
                    : () => AppDialogs.confirm(
                        title: 'Cancel this order?',
                        message: 'You can cancel only while the restaurant is still reviewing it.',
                        confirmLabel: 'Cancel order',
                        buttonColor: AppColors.destructiveFill,
                        onConfirm: controller.cancelOrder,
                      ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.destructive,
                  side: BorderSide(
                    color: AppColors.destructive.withValues(alpha: 0.4),
                  ),
                ),
                icon: controller.cancelling.value
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.cancel_outlined),
                label: const Text('Cancel order'),
              ),
            ],
          ],
        ),
      );
    });
  }

  Widget _detailsCard(OrderRecord order) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(Icons.storefront_rounded, 'Order details'),
          const SizedBox(height: 14),
          _detailRow('Restaurant', order.restaurantName),
          _detailRow('Payment', order.payment),
          if (order.etaMin != null && order.etaMax != null)
            _detailRow(
              'Estimated',
              order.etaMin == order.etaMax
                  ? '${order.etaMin} min after confirmation'
                  : '${order.etaMin}–${order.etaMax} min after confirmation',
            ),
          _detailRow(
            'Deliver to',
            '${order.addressLabel}\n${order.addressLine}',
          ),
          if (order.couponCode != null && order.couponCode!.isNotEmpty)
            _detailRow('Promo code', order.couponCode!),
        ],
      ),
    );
  }

  Widget _itemsCard(OrderRecord order) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(Icons.lunch_dining_rounded, 'Items'),
          const SizedBox(height: 12),
          for (var i = 0; i < order.items.length; i++) ...[
            _itemRow(order.items[i]),
            if (i != order.items.length - 1)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(height: 1),
              ),
          ],
        ],
      ),
    );
  }

  Widget _itemRow(OrderItemRecord item) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.muted,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Text(
            '${item.quantity}x',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.foreground,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.3,
                  fontWeight: FontWeight.w800,
                  color: AppColors.foreground,
                ),
              ),
              if (item.summary.trim().isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  item.summary,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                    color: AppColors.mutedForeground,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          money(item.total),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: AppColors.foreground,
          ),
        ),
      ],
    );
  }

  Widget _totalsCard(OrderRecord order) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(Icons.receipt_long_rounded, 'Receipt'),
          const SizedBox(height: 12),
          SummaryRow('Subtotal', money(order.subtotal)),
          if (order.discount > 0)
            SummaryRow(
              'Discount',
              '- ${money(order.discount)}',
              valueColor: AppColors.success,
            ),
          SummaryRow('Delivery', feeValueLabel(order.delivery)),
          SummaryRow('Tax', money(order.tax)),
          SummaryRow('Service fee', feeValueLabel(order.serviceFee)),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.foreground,
                  ),
                ),
              ),
              Text(
                money(order.total),
                style: TextStyle(
                  fontSize: 20,
                  height: 1.1,
                  letterSpacing: -0.4,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actions(OrderController controller, OrderRecord order) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: controller.goHome,
          icon: const Icon(Icons.home_rounded, size: 19),
          label: const Text('Back to home'),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: controller.browseRestaurants,
                icon: const Icon(Icons.restaurant_menu_rounded, size: 18),
                label: const Text('Browse more'),
              ),
            ),
            if (order.restaurantSlug.isNotEmpty) ...[
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: controller.orderAgain,
                  icon: const Icon(Icons.replay_rounded, size: 18),
                  label: const Text('Order again'),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton.icon(
            onPressed: () => Get.toNamed(AppRoutes.orders),
            icon: const Icon(Icons.receipt_long_outlined, size: 18),
            label: const Text('View my orders'),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, size: 17, color: AppColors.primary),
        const SizedBox(width: 7),
        Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: AppColors.foreground,
          ),
        ),
      ],
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 86,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                height: 1.4,
                fontWeight: FontWeight.w700,
                color: AppColors.mutedForeground,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                height: 1.45,
                fontWeight: FontWeight.w700,
                color: AppColors.foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: emphasize ? AppColors.primarySoft : AppColors.muted,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.mutedForeground,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: emphasize ? AppColors.primary : AppColors.foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
