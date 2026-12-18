import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../data/models/order.dart';
import '../../../routes/app_routes.dart';
import '../controllers/order_controller.dart';

class OrderSuccessView extends StatelessWidget {
  const OrderSuccessView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OrderController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Obx(() {
          final order = controller.order.value;
          if (order == null) return _missing(context, controller);
          return _content(context, controller, order);
        }),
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
                'This screen opens after you place a local demo order. '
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
    final placed = DateFormat('EEE, d MMM � h:mm a').format(order.placedAt);

    return Align(
      alignment: Alignment.topCenter,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _hero(context, order, placed),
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
              const Text(
                'DirectBite demo � no live restaurant, rider, or payment was contacted.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedForeground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hero(BuildContext context, OrderRecord order, String placed) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 22),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFEFF8F2), Color(0xFFFFF5EF)],
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                Container(
                  width: 74,
                  height: 74,
                  decoration: BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.success.withValues(alpha: 0.28),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.check_rounded, color: Colors.white, size: 38),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Text(
                    'ORDER CONFIRMED',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                      color: AppColors.success,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Your order is placed!',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Saved locally for ${order.restaurantName}. Keep this demo receipt for reference.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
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
                _MetaPill(label: 'Total', value: money(order.total), emphasize: true),
              ],
            ),
          ),
        ],
      ),
    );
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
          _detailRow('Deliver to', '${order.addressLabel}\n${order.addressLine}'),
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
            style: const TextStyle(
              fontSize: 9.5,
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
                style: const TextStyle(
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
                  style: const TextStyle(
                    fontSize: 10.5,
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
          style: const TextStyle(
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
          _moneyRow('Subtotal', money(order.subtotal)),
          if (order.discount > 0)
            _moneyRow(
              'Discount',
              '- ${money(order.discount)}',
              valueColor: AppColors.success,
            ),
          _moneyRow(
            'Delivery',
            order.delivery == 0 ? 'Free' : money(order.delivery),
          ),
          _moneyRow('Tax', money(order.tax)),
          _moneyRow(
            'Service fee',
            order.serviceFee == 0 ? 'Free' : money(order.serviceFee),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1),
          ),
          Row(
            children: [
              const Expanded(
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
                style: const TextStyle(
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
          style: const TextStyle(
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
              style: const TextStyle(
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
              style: const TextStyle(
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

  Widget _moneyRow(
    String label,
    String value, {
    Color valueColor = AppColors.foreground,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.mutedForeground,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: valueColor,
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
            style: const TextStyle(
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
