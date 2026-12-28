import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_dialogs.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../data/models/order.dart';
import '../../../routes/app_routes.dart';
import '../../../shared/widgets/app_top_bar.dart';
import '../../shell/controllers/shell_controller.dart';
import '../controllers/orders_controller.dart';

class OrdersView extends StatelessWidget {
  const OrdersView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<OrdersController>();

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
                child: AppTopBar(
                  title: 'My orders',
                  subtitle: 'Live and saved order history',
                  showBrand: false,
                  showAddress: false,
                  showNotifications: false,
                  onBack: _handleBack,
                  trailing: Obx(() {
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: controller.loading.value
                              ? null
                              : controller.refreshRemote,
                          tooltip: 'Refresh',
                          icon: controller.loading.value
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.refresh_rounded),
                        ),
                        if (controller.orders.isNotEmpty &&
                            controller.remoteOrders.isEmpty)
                          TextButton(
                            onPressed: () => _confirmClear(controller),
                            child: const Text('Clear'),
                          ),
                      ],
                    );
                  }),
                ),
              ),
            ),
            Expanded(
              child: Obx(() {
                final orders = controller.orders;
                if (orders.isEmpty) {
                  return Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: EmptyState(
                          icon: Icons.receipt_long_outlined,
                          title: 'No orders yet',
                          message: 'Orders linked to this device appear here and update as the restaurant changes their status.',
                          actionLabel: 'Browse restaurants',
                          onAction: () {
                            if (Get.isRegistered<ShellController>()) {
                              Get.find<ShellController>().changeTab(
                                ShellController.browseTab,
                              );
                            }
                            if (Get.currentRoute == AppRoutes.orders) {
                              Get.back();
                            }
                          },
                        ),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  itemCount: orders.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 860),
                        child: _OrderCard(
                          key: ValueKey(order.serverOrderId ?? order.reference),
                          order: order,
                          controller: controller,
                          initiallyExpanded:
                              order.serverOrderId ==
                              controller.focusedOrderId.value,
                        ),
                      ),
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  void _handleBack() {
    if (Get.currentRoute == AppRoutes.orders) {
      Get.back();
    } else if (Get.isRegistered<ShellController>()) {
      Get.find<ShellController>().goHome();
    } else {
      Get.back();
    }
  }

  void _confirmClear(OrdersController controller) {
    AppDialogs.confirm(
      title: 'Clear order history?',
      message: 'This clears your order list on this device. Orders already placed with restaurants are not affected.',
      confirmLabel: 'Clear',
      buttonColor: AppColors.destructive,
      onConfirm: controller.clearAll,
    );
  }
}

class _OrderCard extends StatefulWidget {
  const _OrderCard({
    super.key,
    required this.order,
    required this.controller,
    this.initiallyExpanded = false,
  });
  final OrderRecord order;
  final OrdersController controller;
  final bool initiallyExpanded;

  @override
  State<_OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<_OrderCard> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  @override
  void didUpdateWidget(covariant _OrderCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initiallyExpanded && !oldWidget.initiallyExpanded) {
      _expanded = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final controller = widget.controller;
    final placed = DateFormat('d MMM yyyy · h:mm a').format(order.placedAt);
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.restaurantName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.foreground,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${order.reference} · $placed',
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
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    money(order.total),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _StatusPill(status: order.status),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          _StatusProgress(status: order.status),
          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 10),
          if (!_expanded)
            for (final item in order.items.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${item.quantity}x ${item.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                    color: AppColors.foreground,
                  ),
                ),
              )
          else ...[
            const Divider(height: 18),
            for (final item in order.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.quantity}x ${item.name}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              height: 1.35,
                              fontWeight: FontWeight.w700,
                              color: AppColors.foreground,
                            ),
                          ),
                          if (item.summary.isNotEmpty)
                            Text(
                              item.summary,
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.mutedForeground,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      money(item.total),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.foreground,
                      ),
                    ),
                  ],
                ),
              ),
            if (order.addressLine.isNotEmpty) ...[
              const SizedBox(height: 4),
              _detailRow('Delivering to', order.addressLine),
            ],
            if (order.payment.isNotEmpty) ...[
              const SizedBox(height: 8),
              _detailRow('Payment', order.payment),
            ],
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _expanded = !_expanded),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: Icon(
                _expanded
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
                size: 17,
              ),
              label: Text(
                _expanded ? 'Hide order details' : 'View order details',
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _pill(Icons.shopping_bag_outlined, order.itemCountLabel),
              _pill(Icons.payments_outlined, order.payment),
              _pill(Icons.location_on_outlined, order.addressLabel),
            ],
          ),
          if (order.needsReviewPrompt) ...[
            const SizedBox(height: 12),
            _ReviewPrompt(order: order, controller: controller),
          ] else if (order.hasReview) ...[
            const SizedBox(height: 10),
            _ReviewThanks(rating: order.rating!),
          ],
          if (order.status == 'placed' &&
              order.serverOrderId?.isNotEmpty == true) ...[
            const SizedBox(height: 8),
            _cancelOrderButton(order, controller),
          ],
        ],
      ),
    );
  }

  Widget _cancelOrderButton(OrderRecord order, OrdersController controller) {
    final orderId = order.serverOrderId!;
    return Obx(() {
      final isCancelling = controller.cancellingOrderId.value == orderId;
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: controller.cancellingOrderId.value != null
              ? null
              : () => AppDialogs.confirm(
                  title: 'Cancel this order?',
                  message: 'You can cancel only while the restaurant is still reviewing it.',
                  confirmLabel: 'Cancel order',
                  buttonColor: AppColors.destructive,
                  onConfirm: () => controller.cancelOrder(order),
                ),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.destructive,
            padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          icon: isCancelling
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.cancel_outlined, size: 16),
          label: const Text('Cancel order'),
        ),
      );
    });
  }

  Widget _pill(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.muted,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.mutedForeground),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: AppColors.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: AppColors.mutedForeground,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 11,
            height: 1.4,
            fontWeight: FontWeight.w600,
            color: AppColors.foreground,
          ),
        ),
      ],
    );
  }
}

class _StatusProgress extends StatelessWidget {
  const _StatusProgress({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    if (status == 'cancelled') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.destructive.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Text(
          'This order is cancelled.',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: AppColors.destructive,
          ),
        ),
      );
    }

    const index = <String, int>{
      'placed': 1,
      'confirmed': 2,
      'preparing': 3,
      'on_the_way': 4,
      'delivered': 5,
    };
    final done = index[status] ?? 1;
    return Row(
      children: [
        for (var i = 1; i <= 5; i++)
          Expanded(
            child: Container(
              height: 5,
              margin: EdgeInsets.only(right: i == 5 ? 0 : 4),
              decoration: BoxDecoration(
                color: i <= done ? AppColors.success : AppColors.border,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    const labels = <String, String>{
      'placed': 'Waiting',
      'confirmed': 'Accepted',
      'preparing': 'Preparing',
      'on_the_way': 'On the way',
      'delivered': 'Delivered',
      'cancelled': 'Cancelled',
    };
    final delivered = status == 'delivered';
    final cancelled = status == 'cancelled';
    final color = delivered
        ? AppColors.success
        : cancelled
        ? AppColors.destructive
        : AppColors.accent;
    final bg = delivered
        ? AppColors.successSoft
        : cancelled
        ? AppColors.destructive.withValues(alpha: 0.08)
        : AppColors.accentSoft;
    final label = labels[status] ?? 'Placed';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _ReviewPrompt extends StatefulWidget {
  const _ReviewPrompt({required this.order, required this.controller});
  final OrderRecord order;
  final OrdersController controller;

  @override
  State<_ReviewPrompt> createState() => _ReviewPromptState();
}

class _ReviewPromptState extends State<_ReviewPrompt> {
  int _selected = 0;
  bool _submitting = false;

  Future<void> _submit() async {
    if (_selected == 0 || _submitting) return;
    setState(() => _submitting = true);
    final saved = await widget.controller.submitReview(
      widget.order,
      rating: _selected,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    AppFeedback.success(
      saved
          ? 'Thanks for your feedback!'
          : 'Could not save your rating. Please try again.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primarySoft.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.star_rounded,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'How was your order?',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.foreground,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => widget.controller.dismissReview(widget.order),
                child: const Text(
                  'Skip',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.mutedForeground,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Optional — your rating helps improve restaurant quality.',
            style: TextStyle(fontSize: 10.5, color: AppColors.mutedForeground),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                GestureDetector(
                  onTap: () => setState(() => _selected = i),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Icon(
                      i <= _selected
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      size: 28,
                      color: i <= _selected
                          ? AppColors.warning
                          : AppColors.mutedForeground,
                    ),
                  ),
                ),
              const Spacer(),
              FilledButton(
                onPressed: _selected == 0 || _submitting ? null : _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  textStyle: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: _submitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Submit'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReviewThanks extends StatelessWidget {
  const _ReviewThanks({required this.rating});
  final int rating;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text(
          'Your rating:',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.mutedForeground,
          ),
        ),
        const SizedBox(width: 6),
        for (var i = 1; i <= 5; i++)
          Icon(
            i <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
            size: 14,
            color: i <= rating ? AppColors.warning : AppColors.border,
          ),
      ],
    );
  }
}
