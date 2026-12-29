import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/app_sheets.dart';
import '../../core/widgets/count_badge.dart';
import '../../core/widgets/icon_action_button.dart';
import '../../services/app_state_service.dart';
import '../../services/notification_service.dart';
import '../sheets/address_sheet.dart';
import '../sheets/favorites_sheet.dart';
import '../sheets/notifications_sheet.dart';

class AppTopBar extends StatelessWidget {
  const AppTopBar({
    super.key,
    this.title,
    this.subtitle,
    this.showBrand = true,
    this.showAddress = false,
    this.showNotifications = true,
    this.showFavorites = true,
    this.onBack,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(16, 10, 16, 6),
  });

  final String? title;
  final String? subtitle;
  final bool showBrand;
  final bool showAddress;
  final bool showNotifications;
  final bool showFavorites;
  final VoidCallback? onBack;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Row(
            children: [
              if (onBack != null)
                IconActionButton(
                  icon: Icons.arrow_back_rounded,
                  onTap: onBack!,
                  tooltip: 'Back',
                )
              else if (showAddress)
                const Expanded(child: _AddressButton())
              else if (showBrand)
                const Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _Brand(),
                  ),
                ),
              if (onBack != null && title != null)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: AppColors.mutedForeground),
                          ),
                      ],
                    ),
                  ),
                )
              else if (!showAddress && (onBack != null || !showBrand))
                const Spacer(),
              if (trailing != null) ...[const SizedBox(width: 6), trailing!],
              if (showFavorites) ...[
                const SizedBox(width: 4),
                Obx(() {
                  final count = Get.find<AppStateService>().favorites.length;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      IconActionButton(
                        icon: Icons.favorite_border_rounded,
                        onTap: () => AppSheets.show(const FavoritesSheet()),
                        tooltip: 'Favourites',
                      ),
                      if (count > 0)
                        Positioned(
                          top: -2,
                          right: -2,
                          child: CountBadge(count),
                        ),
                    ],
                  );
                }),
              ],
              if (showNotifications) ...[
                const SizedBox(width: 4),
                Obx(() {
                  final count = Get.find<NotificationService>().unread;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      IconActionButton(
                        icon: Icons.notifications_none_rounded,
                        onTap: () => AppSheets.show(const NotificationsSheet()),
                        tooltip: 'Notifications',
                      ),
                      if (count > 0)
                        Positioned(
                          top: -2,
                          right: -2,
                          child: CountBadge(count),
                        ),
                    ],
                  );
                }),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final appState = Get.find<AppStateService>();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(
            Icons.restaurant_rounded,
            color: Colors.white,
            size: 20,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => AppSheets.show(const AddressSheet()),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Obx(() {
                  final address = appState.selectedAddress;
                  final label = address == null
                      ? 'Set your location'
                      : '${address.label} • ${address.line}';
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'DirectBite',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: AppColors.foreground,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            size: 12,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                height: 1.2,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.1,
                                color: AppColors.mutedForeground,
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 14,
                            color: AppColors.mutedForeground,
                          ),
                        ],
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AddressButton extends StatelessWidget {
  const _AddressButton();

  @override
  Widget build(BuildContext context) {
    final appState = Get.find<AppStateService>();
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => AppSheets.show(const AddressSheet()),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Obx(() {
            final address = appState.selectedAddress;
            return Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.location_on_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            address == null
                                ? 'Set your location'
                                : 'Delivering to',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              height: 1.1,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        address == null ? 'Choose a delivery address' : ' · ',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          height: 1.2,
                          fontWeight: FontWeight.w800,
                          color: AppColors.foreground,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
