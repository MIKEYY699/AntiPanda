import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/order.dart';
import '../../../core/widgets/motion.dart';

String orderStatusLabel(String status) => switch (status) {
  'confirmed' => 'Accepted by the restaurant',
  'preparing' => 'Being prepared',
  'on_the_way' => 'On the way',
  'delivered' => 'Delivered',
  'cancelled' => 'Cancelled',
  _ => 'Waiting for the restaurant',
};

/// How far an order has come, as five short lines.
class OrderProgress extends StatelessWidget {
  const OrderProgress({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final done = OrderRecord.statusFlow.indexOf(status);
    return ExcludeSemantics(
      child: Row(
        spacing: 4,
        children: [
          for (var i = 0; i < OrderRecord.statusFlow.length; i++)
            Expanded(
              child: AnimatedContainer(
                duration: Motion.of(context, Motion.slow),
                curve: Motion.curve,
                height: 4,
                decoration: BoxDecoration(
                  color: i <= (done < 0 ? 0 : done)
                      ? AppColors.success
                      : AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
