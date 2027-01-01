import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/app_sheets.dart';
import '../../../core/widgets/link_row.dart';
import '../../../routes/app_routes.dart';
import '../../../services/app_state_service.dart';
import '../../../services/appearance_service.dart';
import '../../../services/auth_service.dart';
import '../../../services/device_data.dart';
import '../../../services/notification_service.dart';
import '../../../shared/sheets/address_sheet.dart';
import '../../../shared/sheets/appearance_sheet.dart';
import '../../../shared/sheets/contact_sheet.dart';
import '../../../shared/sheets/favorites_sheet.dart';
import '../../../shared/sheets/notifications_sheet.dart';
import '../../../shared/widgets/app_top_bar.dart';
import '../../orders/controllers/orders_controller.dart';
import '../../../core/widgets/motion.dart';

class AccountView extends StatefulWidget {
  const AccountView({super.key});

  @override
  State<AccountView> createState() => _AccountViewState();
}

class _AccountViewState extends State<AccountView> {
  bool _signingOut = false;
  bool _deletingAccount = false;

  Future<void> _signOut(AuthService auth) async {
    if (_signingOut) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(Icons.logout_rounded, color: AppColors.destructive),
        title: const Text('Sign out of DirectBite?'),
        content: const Text(
          'This removes your saved addresses, favourites and cart from '
          'this phone. Your orders come back when you sign in again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.destructiveFill,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _signingOut = true);
    try {
      await auth.signOut();
      clearPersonalDeviceData();
      Get.offAllNamed(AppRoutes.auth, arguments: const {'signedOut': true});
    } catch (_) {
      AppFeedback.error('Could not sign out. Please try again.');
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  /// Deletes the account. A guest has none to speak of, so for them this is
  /// "clear my details" and they stay in the app.
  Future<void> _deleteAccount(AuthService auth) async {
    if (_deletingAccount) return;
    final guest = auth.isGuest;

    // Deleting wipes the phone number and address the rider needs.
    if (Get.isRegistered<OrdersController>() &&
        Get.find<OrdersController>().hasOrderOnTheWay) {
      AppFeedback.error(
        'You have an order on the way. Try again once it is delivered.',
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(Icons.warning_amber_rounded, color: AppColors.destructive),
        title: Text(guest ? 'Clear your details?' : 'Delete your account?'),
        content: Text(
          guest
              ? 'This removes your name, phone number, addresses, favourites, '
                    'cart and past orders. They cannot be brought back.'
              : 'This permanently deletes your account and account-linked data. '
                    'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.destructiveFill,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(guest ? 'Clear details' : 'Delete account'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deletingAccount = true);
    try {
      await auth.deleteAccount();
      try {
        await auth.signOut();
      } catch (_) {}

      clearPersonalDeviceData();

      if (!mounted) return;
      if (guest) {
        AppFeedback.success('Your details have been cleared.');
        return;
      }
      AppFeedback.success('Your account has been deleted.');
      Get.offAllNamed(AppRoutes.auth, arguments: const {'signedOut': true});
    } catch (_) {
      if (mounted) {
        AppFeedback.error(
          guest
              ? 'Could not clear your details. Please try again.'
              : 'Could not delete your account. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _deletingAccount = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthService>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const AppTopBar(
              title: 'Account',
              showFavorites: false,
              showNotifications: false,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  8,
                  16,
                  MediaQuery.paddingOf(context).bottom + 24,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Obx(() {
                      final signedIn = auth.user.value != null;
                      final guest = auth.isGuest;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: revealAll([
                          if (signedIn)
                            _Profile(auth: auth)
                          else
                            const _SignInPrompt(),
                          if (guest) ...[
                            const SizedBox(height: 16),
                            const _SignInButton(),
                          ],
                          const SizedBox(height: 24),
                          const _SavedDetails(),
                          if (signedIn) ...[
                            SizedBox(height: guest ? 12 : 24),
                            if (!guest) ...[
                              OutlinedButton(
                                onPressed: _signingOut
                                    ? null
                                    : () => _signOut(auth),
                                child: Text(
                                  _signingOut ? 'Signing out…' : 'Sign out',
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                            TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.destructive,
                                minimumSize: const Size(0, 48),
                              ),
                              onPressed: _deletingAccount
                                  ? null
                                  : () => _deleteAccount(auth),
                              child: Text(switch ((guest, _deletingAccount)) {
                                (true, false) => 'Clear my details',
                                (true, true) => 'Clearing…',
                                (false, false) => 'Delete account',
                                (false, true) => 'Deleting account…',
                              }),
                            ),
                          ],
                        ]),
                      );
                    }),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Profile extends StatelessWidget {
  const _Profile({required this.auth});

  final AuthService auth;

  @override
  Widget build(BuildContext context) {
    final guest = auth.isGuest;
    final name = guest ? 'Guest' : auth.displayName;
    final contact = guest ? 'Ordering without an account' : auth.contactLabel;
    return Row(
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: AppColors.primarySoft,
          child: Icon(Icons.person_rounded, size: 28, color: AppColors.primary),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (contact.isNotEmpty && contact != name)
                Text(
                  contact,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.detail,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SignInPrompt extends StatelessWidget {
  const _SignInPrompt();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Sign in to see your orders on any phone.',
          style: AppText.detail.copyWith(fontSize: 14),
        ),
        const SizedBox(height: 14),
        const _SignInButton(),
      ],
    );
  }
}

class _SignInButton extends StatelessWidget {
  const _SignInButton();

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: () => Get.toNamed(AppRoutes.auth),
    child: const Text('Sign in or create account'),
  );
}

/// What the app remembers for the customer, signed in or not.
class _SavedDetails extends StatelessWidget {
  const _SavedDetails();

  @override
  Widget build(BuildContext context) {
    final appState = Get.find<AppStateService>();
    final notifications = Get.find<NotificationService>();
    final appearance = Get.find<AppearanceService>();
    return Obx(() {
      final addresses = appState.addresses.length;
      final favourites = appState.favorites.length;
      final unread = notifications.unread;
      return LinkGroup(
        children: [
          LinkRow(
            icon: Icons.location_on_outlined,
            title: 'Addresses',
            detail: addresses == 0 ? 'None saved' : '$addresses saved',
            onTap: () => AppSheets.show(const AddressSheet()),
          ),
          LinkRow(
            icon: Icons.phone_outlined,
            title: 'Contact details',
            detail: appState.hasValidContact
                ? '${appState.customerName.value.trim()} · '
                      '${appState.customerPhone.value.trim()}'
                : 'Name and phone number for orders',
            onTap: () => AppSheets.show(const ContactSheet()),
          ),
          LinkRow(
            icon: Icons.favorite_border_rounded,
            title: 'Favourites',
            detail: favourites == 0 ? 'None saved' : '$favourites saved',
            onTap: () => AppSheets.show(const FavoritesSheet()),
          ),
          LinkRow(
            icon: Icons.notifications_none_rounded,
            title: 'Notifications',
            detail: unread == 0 ? 'No new ones' : '$unread new',
            onTap: () => AppSheets.show(const NotificationsSheet()),
          ),
          LinkRow(
            icon: Icons.dark_mode_outlined,
            title: 'Appearance',
            detail: AppearanceService.labels[appearance.mode.value]!,
            onTap: () => AppSheets.show(const AppearanceSheet()),
          ),
        ],
      );
    });
  }
}
