import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../controllers/checkout_controller.dart';

class CartAddressCard extends StatelessWidget {
  const CartAddressCard({super.key, required this.controller});

  final CheckoutController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final address = controller.address;
      return AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.location_on_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 7),
                const Expanded(
                  child: Text(
                    'Deliver to',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.foreground,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: controller.openAddressSheet,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(address == null ? 'Add address' : 'Change'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (address == null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.muted,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'No delivery address yet',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.foreground,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Add one so we can check which restaurants deliver to you.',
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                        color: AppColors.mutedForeground,
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: controller.openAddressSheet,
                      icon: const Icon(
                        Icons.add_location_alt_rounded,
                        size: 17,
                      ),
                      label: const Text('Add a delivery address'),
                    ),
                  ],
                ),
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.muted,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        address.label.toLowerCase() == 'work'
                            ? Icons.work_rounded
                            : Icons.home_rounded,
                        size: 18,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            address.label,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.foreground,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            address.fullLine,
                            style: const TextStyle(
                              fontSize: 11,
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                              color: AppColors.mutedForeground,
                            ),
                          ),
                          if (address.note.trim().isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              address.note,
                              style: const TextStyle(
                                fontSize: 10.5,
                                height: 1.35,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (address != null) ...[
              const SizedBox(height: 9),
              Row(
                children: [
                  Icon(
                    controller.outOfZone
                        ? Icons.error_outline_rounded
                        : Icons.check_circle_outline_rounded,
                    size: 14,
                    color: controller.outOfZone
                        ? AppColors.destructive
                        : AppColors.success,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      controller.outOfZone
                          ? '${controller.cart.restaurant.value?.name ?? 'This store'} does not deliver to ${address.shortArea}.'
                          : 'Within the store’s delivery zones.',
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                        color: controller.outOfZone
                            ? AppColors.destructive
                            : AppColors.success,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    });
  }
}
