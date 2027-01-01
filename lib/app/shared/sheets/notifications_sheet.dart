import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_sheet_scaffold.dart';
import '../../services/notification_service.dart';
import '../../core/widgets/app_card.dart';

class NotificationsSheet extends StatefulWidget {
  const NotificationsSheet({super.key});

  @override
  State<NotificationsSheet> createState() => _NotificationsSheetState();
}

class _NotificationsSheetState extends State<NotificationsSheet> {
  final _service = Get.find<NotificationService>();

  @override
  void initState() {
    super.initState();
    _service.markAllRead();
  }

  @override
  Widget build(BuildContext context) {
    return AppSheetScaffold(
      title: 'Notifications',
      onClose: Get.back,
      headerPadding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
      bodyPadding: EdgeInsets.zero,
      maxHeightFactor: 0.72,
      body: Obx(() {
        final items = _service.items.toList();
        if (items.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Text('You’re all caught up', textAlign: TextAlign.center),
          );
        }
        return ListView.separated(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final n = items[index];
            final time = DateTime.parse(n['created_at'] as String).toLocal();
            return CardShadow(
              radius: 18,
              child: Material(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  // News without an order has nothing more to open.
                  onTap: NotificationService.orderIdFrom(n) == null
                      ? null
                      : () async {
                          Get.back();
                          await _service.openOrderNotification(n);
                        },
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          n['title'] as String,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(n['message'] as String),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('d MMM, h:mm a').format(time),
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      }),
    );
  }
}
