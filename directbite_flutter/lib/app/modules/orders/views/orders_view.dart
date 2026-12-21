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
                  subtitle: 'Saved on this device',
                  showBrand: false,
                  showAddress: false,
                  showNotifications: false,
                  onBack: Get.back,
                  trailing: Obx(() {
                    if (controller.orders.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return TextButton(
                      onPressed: () => _confirmClear(controller),
                      child: const Text('Clear'),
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
                          message:
                              'Orders you place in this demo are saved here on this device.',
                          actionLabel: 'Browse restaurants',
                          onAction: () {
                            Get.back();
                            if (Get.isRegistered<ShellController>()) {
                              Get.find<ShellController>().changeTab(
                                ShellController.browseTab,
                              );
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
                        child: _OrderCard(order: order, controller: controller),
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

  void _confirmClear(OrdersController controller) {
    AppDialogs.confirm(
      title: 'Clear order history?',
      message: 'This removes locally saved demo orders from this device.',
      confirmLabel: 'Clear',
      buttonColor: AppColors.destructive,
      onConfirm: controller.clearAll,
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.controller});
  final OrderRecord order;
  final OrdersController controller;

  @override
  Widget build(BuildContext context) {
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
          const Divider(height: 1),
          const SizedBox(height: 10),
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
            ),
          if (order.items.length > 3)
            Text(
              '+ ${order.items.length - 3} more',
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppColors.mutedForeground,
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
        ],
      ),
    );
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
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final delivered = status == 'delivered';
    final color = delivered ? AppColors.success : AppColors.accent;
    final bg = delivered ? AppColors.successSoft : AppColors.accentSoft;
    final label = delivered ? 'Delivered' : 'Placed';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(
        label,
        style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: color),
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
              const Icon(Icons.star_rounded, size: 16, color: AppColors.primary),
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
                      i <= _selected ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: 28,
                      color: i <= _selected ? AppColors.warning : AppColors.mutedForeground,
                    ),
                  ),
                ),
              const Spacer(),
              FilledButton(
                onPressed: _selected == 0
                    ? null
                    : () {
                        widget.controller.submitReview(widget.order, rating: _selected);
                        AppFeedback.success('Thanks for your feedback!');
                      },
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
                child: const Text('Submit'),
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
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.mutedForeground),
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
