import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/app_feedback.dart';
import '../../core/utils/app_sheets.dart';
import '../../core/utils/app_dialogs.dart';
import '../../core/widgets/address_icon.dart';
import '../../core/widgets/app_sheet_scaffold.dart';
import '../../data/models/address.dart';
import '../../services/app_state_service.dart';
import 'add_address_sheet.dart';
import '../../core/widgets/app_card.dart';

class AddressSheet extends StatelessWidget {
  const AddressSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = Get.find<AppStateService>();

    return AppSheetScaffold(
      title: 'Deliver to',
      subtitle: 'Choose where this order should arrive.',
      onClose: Get.back,
      bodyPadding: EdgeInsets.zero,
      footer: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => AppSheets.replaceWith(const AddAddressSheet()),
            icon: const Icon(Icons.add_location_alt_rounded, size: 19),
            label: const Text('Add a new address'),
          ),
        ),
      ),
      body: Obx(() {
        if (appState.addresses.isEmpty) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                'No saved addresses yet. Add your first delivery spot below.',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.mutedForeground),
              ),
            ),
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          itemCount: appState.addresses.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final address = appState.addresses[index];
            final selected = address.id == appState.selectedAddressId.value;
            return _AddressTile(
              address: address,
              selected: selected,
              onTap: () {
                appState.selectAddress(address.id);
                Get.back();
                AppFeedback.success('Delivering to ${address.label}');
              },
              onEdit: () =>
                  AppSheets.replaceWith(AddAddressSheet(address: address)),
              onDelete: () => AppDialogs.confirm(
                title: 'Delete address?',
                message: 'Remove ${address.label} from your saved addresses?',
                confirmLabel: 'Delete',
                buttonColor: AppColors.destructiveFill,
                onConfirm: () {
                  appState.removeAddress(address.id);
                  AppFeedback.info('${address.label} address deleted');
                },
              ),
              onSetDefault: () {
                appState.setDefaultAddress(address.id);
                AppFeedback.success('${address.label} set as default');
              },
            );
          },
        );
      }),
    );
  }
}

class _AddressTile extends StatelessWidget {
  const _AddressTile({
    required this.address,
    required this.selected,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.onSetDefault,
  });

  final AddressModel address;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onSetDefault;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: CardShadow(
          radius: 18,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primarySoft : AppColors.muted,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: AddressIcon(
                    address.label,
                    size: 20,
                    color: selected
                        ? AppColors.primary
                        : AppColors.mutedForeground,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              address.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (address.isDefault) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.accentSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Default',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.accent,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        address.fullLine,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: AppColors.mutedForeground,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (address.note.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          address.note,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                PopupMenuButton<String>(
                  tooltip: 'Address actions',
                  onSelected: (value) {
                    if (value == 'edit') onEdit();
                    if (value == 'default') onSetDefault();
                    if (value == 'delete') onDelete();
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit address'),
                    ),
                    if (!address.isDefault)
                      const PopupMenuItem(
                        value: 'default',
                        child: Text('Set as default'),
                      ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete address'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
