import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_dialogs.dart';
import '../../../core/utils/app_sheets.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../data/models/order.dart';
import '../../../routes/app_routes.dart';
import '../../../shared/widgets/app_top_bar.dart';
import '../../shell/controllers/shell_controller.dart';
import '../controllers/orders_controller.dart';
import '../widgets/order_details_sheet.dart';
import '../widgets/order_status.dart';
import '../../../core/widgets/motion.dart';

/// Orders on their way first, then the past ones. Tap one for its details.
///
/// It is both a tab and a page of its own, opened from a receipt or from a
/// notification.
class OrdersView extends StatefulWidget {
  const OrdersView({super.key});

  @override
  State<OrdersView> createState() => _OrdersViewState();
}

class _OrdersViewState extends State<OrdersView> {
  final _controller = Get.find<OrdersController>();
  Worker? _focusWorker;
  bool _isPage = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isPage = ModalRoute.of(context)?.settings.name == AppRoutes.orders;
    if (!_isPage || _focusWorker != null) return;
    // A notification names the order to open.
    _focusWorker = ever(_controller.focusedOrderId, (_) => _openFocused());
    WidgetsBinding.instance.addPostFrameCallback((_) => _openFocused());
  }

  @override
  void dispose() {
    _focusWorker?.dispose();
    super.dispose();
  }

  void _openFocused() {
    final id = _controller.focusedOrderId.value;
    if (id == null || !mounted) return;
    _controller.focusedOrderId.value = null;
    final order = _controller.orders.firstWhereOrNull(
      (order) => order.serverOrderId == id,
    );
    if (order != null) _open(order);
  }

  void _open(OrderRecord order) =>
      AppSheets.show(OrderDetailsSheet(reference: order.reference));

  void _browse() {
    Get.find<ShellController>().changeTab(ShellController.browseTab);
    if (_isPage) Get.until((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Obx(() {
          final orders = _controller.orders;
          // Orders from the server cannot be cleared from the phone.
          final canClear =
              orders.isNotEmpty && _controller.remoteOrders.isEmpty;
          return Column(
            children: [
              AppTopBar(
                title: 'Orders',
                showFavorites: false,
                showNotifications: false,
                onBack: _isPage ? Get.back : null,
                trailing: canClear
                    ? TextButton(
                        onPressed: _confirmClear,
                        child: const Text('Clear'),
                      )
                    : null,
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => _controller.refreshRemote(ratings: true),
                  color: AppColors.primary,
                  backgroundColor: AppColors.card,
                  child: FadeSwap(
                    fill: true,
                    child: KeyedSubtree(
                      key: ValueKey(orders.isEmpty),
                      child: orders.isEmpty ? _empty() : _list(orders),
                    ),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _empty() {
    final failed = _controller.error.value != null;
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.paddingOf(context).bottom + 16,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight:
                (box.maxHeight - MediaQuery.paddingOf(context).bottom - 32)
                    .clamp(0, double.infinity),
          ),
          child: Center(
            child: failed
                ? EmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: 'Your orders did not load',
                    message: 'Check your internet connection and try again.',
                    actionLabel: 'Try again',
                    onAction: _controller.refreshRemote,
                  )
                : EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No orders yet',
                    message: 'After you order, you can follow it here.',
                    actionLabel: 'Browse restaurants',
                    onAction: _browse,
                  ),
          ),
        ),
      ),
    );
  }

  Widget _list(List<OrderRecord> orders) {
    final active = orders.where((order) => order.isActive).toList();
    final past = orders.where((order) => !order.isActive).toList();
    final titleStyle = Theme.of(context).textTheme.titleLarge;
    final side = ((MediaQuery.sizeOf(context).width - 640) / 2).clamp(
      0.0,
      double.infinity,
    );
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        side,
        8,
        side,
        MediaQuery.paddingOf(context).bottom + 24,
      ),
      children: [
        LiveColumn(
          children: [
            if (active.isNotEmpty)
              Padding(
                key: const ValueKey('active'),
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Text('In progress', style: titleStyle),
              ),
            for (final order in active)
              Padding(
                key: ValueKey('active ${order.reference}'),
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: _ActiveOrder(order: order, onTap: () => _open(order)),
              ),
            if (past.isNotEmpty)
              Padding(
                key: const ValueKey('past'),
                padding: EdgeInsets.fromLTRB(
                  16,
                  active.isEmpty ? 0 : 16,
                  16,
                  4,
                ),
                child: Text('Past orders', style: titleStyle),
              ),
            for (final (index, order) in past.indexed)
              Column(
                key: ValueKey('past ${order.reference}'),
                children: [
                  if (index > 0) const Divider(indent: 16, endIndent: 16),
                  _PastOrder(order: order, onTap: () => _open(order)),
                ],
              ),
          ],
        ),
      ],
    );
  }

  void _confirmClear() {
    AppDialogs.confirm(
      title: 'Clear order history?',
      message: 'This clears your order list on this device. Orders already placed with restaurants are not affected.',
      confirmLabel: 'Clear',
      buttonColor: AppColors.destructiveFill,
      onConfirm: _controller.clearAll,
    );
  }
}

class _ActiveOrder extends StatelessWidget {
  const _ActiveOrder({required this.order, required this.onTap});

  final OrderRecord order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LiveText(
            orderStatusLabel(order.status),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          OrderProgress(status: order.status),
          const SizedBox(height: 14),
          Text(
            order.restaurantName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.name,
          ),
          Text(
            '${order.itemCountLabel} · ${money(order.total)} · '
            '${DateFormat('h:mm a').format(order.placedAt)}',
            style: AppText.detail,
          ),
        ],
      ),
    );
  }
}

class _PastOrder extends StatelessWidget {
  const _PastOrder({required this.order, required this.onTap});

  final OrderRecord order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sameYear = order.placedAt.year == DateTime.now().year;
    final date = DateFormat(sameYear ? 'd MMM' : 'd MMM yyyy');
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.restaurantName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.name,
                  ),
                  Text(
                    [
                      date.format(order.placedAt),
                      order.itemCountLabel,
                      if (!order.isDelivered) orderStatusLabel(order.status),
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.detail,
                  ),
                  if (order.needsReviewPrompt)
                    Text(
                      'Rate this order',
                      style: AppText.detail.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(money(order.total), style: AppText.name),
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: AppColors.mutedForeground,
            ),
          ],
        ),
      ),
    );
  }
}
