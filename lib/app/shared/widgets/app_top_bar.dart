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
    this.showAddress = false,
    this.showNotifications = true,
    this.showFavorites = true,
    this.onBack,
    this.trailing,
    this.onColor = false,
    this.addressGone = 0,
    this.padding = const EdgeInsets.fromLTRB(16, 10, 16, 6),
  });

  final String? title;
  final bool showAddress;
  final bool showNotifications;
  final bool showFavorites;
  final VoidCallback? onBack;
  final Widget? trailing;

  /// White text and buttons, for a coloured background.
  final bool onColor;

  /// From 0 to 1: how far the address has faded up and away.
  final double addressGone;
  final EdgeInsetsGeometry padding;

  /// The height with the default padding, which grows with the phone's text
  /// size. A sliver app bar has to know it beforehand.
  static double heightWithAddress(BuildContext context) {
    final text = MediaQuery.textScalerOf(context);
    final lines = (text.scale(12.5) + text.scale(16)) * 1.3 + 10;
    return 16 + (lines < 48 ? 48 : lines.ceilToDouble());
  }

  Widget _badge(int count) => onColor
      ? CountBadge(
          count,
          color: Colors.white,
          textStyle: TextStyle(
            color: AppColors.primaryFill,
            fontSize: 10,
            height: 1.1,
            fontWeight: FontWeight.w800,
          ),
        )
      : CountBadge(count);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: ConstrainedBox(
        // The same height on every tab, with or without buttons.
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            if (onBack != null) ...[
              IconActionButton(
                icon: Icons.arrow_back_rounded,
                onTap: onBack!,
                tooltip: 'Back',
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: showAddress
                  ? IgnorePointer(
                      ignoring: addressGone > 0.5,
                      child: ExcludeSemantics(
                        excluding: addressGone == 1,
                        child: Opacity(
                          opacity: 1 - addressGone,
                          child: Transform.translate(
                            offset: Offset(0, -14 * addressGone),
                            child: _AddressButton(onColor: onColor),
                          ),
                        ),
                      ),
                    )
                  : Semantics(
                      header: true,
                      child: Text(
                        title ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ),
            ),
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
                      onColor: onColor,
                    ),
                    if (count > 0)
                      Positioned(top: -2, right: -2, child: _badge(count)),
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
                      onColor: onColor,
                    ),
                    if (count > 0)
                      Positioned(top: -2, right: -2, child: _badge(count)),
                  ],
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}

class _AddressButton extends StatelessWidget {
  const _AddressButton({required this.onColor});

  final bool onColor;

  @override
  Widget build(BuildContext context) {
    final appState = Get.find<AppStateService>();
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => AppSheets.show(const AddressSheet()),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Obx(() {
            final address = appState.selectedAddress;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  address == null
                      ? 'Deliver to'
                      : 'Deliver to ${address.label}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.3,
                    fontWeight: FontWeight.w500,
                    color: onColor
                        ? Colors.white.withValues(alpha: 0.9)
                        : AppColors.mutedForeground,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        address?.line ?? 'Add your address',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.3,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                          color: onColor ? Colors.white : AppColors.foreground,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: onColor ? Colors.white : AppColors.primary,
                    ),
                  ],
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
