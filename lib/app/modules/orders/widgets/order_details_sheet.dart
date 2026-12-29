import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_dialogs.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_sheet_scaffold.dart';
import '../../../core/widgets/summary_row.dart';
import '../../../data/models/order.dart';
import '../controllers/orders_controller.dart';
import 'order_status.dart';

/// Everything about one order. It keeps up with status changes while open.
class OrderDetailsSheet extends StatelessWidget {
  const OrderDetailsSheet({super.key, required this.reference});

  final String reference;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OrdersController>();
    return Obx(() {
      final order = controller.orders.firstWhereOrNull(
        (order) => order.reference == reference,
      );
      if (order == null) {
        return AppSheetScaffold(
          title: 'Order',
          onClose: Get.back,
          body: Text(
            'This order is no longer in your list.',
            style: AppText.detail,
          ),
        );
      }
      return AppSheetScaffold(
        title: order.restaurantName,
        subtitle: orderStatusLabel(order.status),
        onClose: Get.back,
        bodyPadding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        body: _content(order, controller),
      );
    });
  }

  Widget _content(OrderRecord order, OrdersController controller) {
    final cancelling = controller.cancellingOrderId.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (order.isActive) ...[
          OrderProgress(status: order.status),
          const SizedBox(height: 20),
        ],
        if (order.needsReviewPrompt) ...[
          _RateOrder(order: order, controller: controller),
          const SizedBox(height: 20),
        ],
        for (final item in order.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${item.quantity} × ${item.name}',
                        style: AppText.name,
                      ),
                      if (item.summary.isNotEmpty)
                        Text(item.summary, style: AppText.detail),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(money(item.total), style: AppText.name),
              ],
            ),
          ),
        const Padding(
          padding: EdgeInsets.only(top: 4, bottom: 14),
          child: Divider(),
        ),
        SummaryRow('Subtotal', money(order.subtotal)),
        if (order.discount > 0)
          SummaryRow(
            order.couponCode == null
                ? 'Discount'
                : 'Discount (${order.couponCode})',
            '- ${money(order.discount)}',
            valueColor: AppColors.success,
          ),
        SummaryRow('Delivery', feeValueLabel(order.delivery)),
        SummaryRow('Tax', money(order.tax)),
        SummaryRow('Service fee', feeValueLabel(order.serviceFee)),
        SummaryRow(
          'Total',
          money(order.total),
          labelStyle: AppText.name,
          valueStyle: AppText.name,
        ),
        const Padding(
          padding: EdgeInsets.only(top: 7, bottom: 14),
          child: Divider(),
        ),
        if (order.addressLine.isNotEmpty)
          _fact('Delivery address', order.addressLine),
        if (order.payment.isNotEmpty) _fact('Payment', order.payment),
        _fact(
          'Placed',
          DateFormat('d MMM yyyy, h:mm a').format(order.placedAt),
        ),
        _fact('Order number', order.reference),
        if (order.hasReview) _fact('Your rating', '${order.rating} out of 5'),
        if (order.canCancel) ...[
          const SizedBox(height: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.destructive,
            ),
            onPressed: cancelling != null
                ? null
                : () => AppDialogs.confirm(
                    title: 'Cancel this order?',
                    message: 'You can cancel only while the restaurant is still reviewing it.',
                    cancelLabel: 'Keep order',
                    confirmLabel: 'Cancel order',
                    buttonColor: AppColors.destructiveFill,
                    onConfirm: () => controller.cancelOrder(order),
                  ),
            child: Text(
              cancelling == order.serverOrderId
                  ? 'Cancelling…'
                  : 'Cancel order',
            ),
          ),
        ],
      ],
    );
  }

  Widget _fact(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.detail),
        Text(value, style: AppText.name.copyWith(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}

class _RateOrder extends StatefulWidget {
  const _RateOrder({required this.order, required this.controller});

  final OrderRecord order;
  final OrdersController controller;

  @override
  State<_RateOrder> createState() => _RateOrderState();
}

class _RateOrderState extends State<_RateOrder> {
  int _stars = 0;
  bool _sending = false;

  Future<void> _send() async {
    setState(() => _sending = true);
    final saved = await widget.controller.submitReview(
      widget.order,
      rating: _stars,
    );
    if (mounted) setState(() => _sending = false);
    if (saved) {
      AppFeedback.success('Thanks for your feedback!');
    } else {
      AppFeedback.error('Could not save your rating. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('How was your order?', style: AppText.name)),
            TextButton(
              onPressed: () => widget.controller.dismissReview(widget.order),
              child: const Text('Skip'),
            ),
          ],
        ),
        Row(
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                tooltip: plural(i, 'star'),
                isSelected: i <= _stars,
                onPressed: () => setState(() => _stars = i),
                icon: Icon(
                  Icons.star_outline_rounded,
                  size: 30,
                  color: AppColors.mutedForeground,
                ),
                selectedIcon: Icon(
                  Icons.star_rounded,
                  size: 30,
                  color: AppColors.warning,
                ),
              ),
          ],
        ),
        if (_stars > 0) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _sending ? null : _send,
              child: Text(_sending ? 'Sending…' : 'Send rating'),
            ),
          ),
        ],
      ],
    );
  }
}
