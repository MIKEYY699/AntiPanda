import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/utils/app_feedback.dart';
import '../core/utils/app_sheets.dart';
import '../modules/orders/controllers/orders_controller.dart';
import '../routes/app_routes.dart';
import '../shared/sheets/notifications_sheet.dart';

/// Keeps the customer's notifications up to date.
class NotificationService extends GetxService {
  final items = <Map<String, dynamic>>[].obs;

  StreamSubscription<AuthState>? _auth;
  StreamSubscription<List<Map<String, dynamic>>>? _rows;
  String? _userId;

  /// Notifications already seen by this app. Null until the first ones load.
  Set<Object?>? _known;
  DateTime? _openedAt;

  int get unread => items.where((n) => n['is_read'] != true).length;

  static String? orderIdFrom(Map<String, dynamic> payload) {
    String? readId(dynamic value) {
      if (value is String && value.isNotEmpty) return value;
      return null;
    }

    String? fromMap(Map<dynamic, dynamic> value) {
      final directId = readId(value['order_id'] ?? value['orderId']);
      if (directId != null) return directId;

      for (final key in ['data', 'payload', 'metadata']) {
        final nested = value[key];
        if (nested is Map) {
          final id = fromMap(nested);
          if (id != null) return id;
        } else if (nested is String) {
          try {
            final decoded = jsonDecode(nested);
            if (decoded is Map) {
              final id = fromMap(decoded);
              if (id != null) return id;
            }
          } on FormatException {
            // This field may be ordinary text instead of encoded metadata.
          }
        }
      }
      return null;
    }

    return fromMap(payload);
  }

  Future<void> openOrderNotification(Map<String, dynamic> payload) async {
    final orderId = orderIdFrom(payload);
    if (orderId == null) {
      AppFeedback.error('This notification is not linked to an order.');
      return;
    }
    if (!Get.isRegistered<OrdersController>()) {
      AppFeedback.error('Could not open the order. Please try again.');
      return;
    }

    final orders = Get.find<OrdersController>();
    if (!await orders.focusOrder(orderId)) {
      AppFeedback.error(
        'Could not find the order linked to this notification.',
      );
      return;
    }
    if (Get.currentRoute != AppRoutes.orders) {
      Get.toNamed(AppRoutes.orders);
    }
  }

  @override
  void onInit() {
    super.onInit();
    try {
      final client = Supabase.instance.client;
      // The customer is signed in at the first order, so wait for that.
      _auth = client.auth.onAuthStateChange.listen(
        (state) => _listen(state.session?.user.id),
        onError: (_) {},
      );
      _listen(client.auth.currentUser?.id);
    } catch (_) {
      // Supabase is not configured.
    }
  }

  void _listen(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _rows?.cancel();
    items.clear();
    _known = null;
    if (userId == null) return;
    _rows = Supabase.instance.client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(30)
        .listen(receive, onError: (_) {});
  }

  /// The latest rows. Anything that was not there before is shown on screen:
  /// phones do not show an alert for the app that is open.
  void receive(List<Map<String, dynamic>> rows) {
    final known = _known;
    _known = {...?known, for (final row in rows) row['id']};
    items.assignAll(rows);
    if (known == null) return; // the first load is not news
    final fresh = rows
        .where((n) => n['is_read'] != true && !known.contains(n['id']))
        .firstOrNull;
    if (fresh != null) _announce(fresh);
  }

  void _announce(Map<String, dynamic> notification) {
    // Its alert was just tapped, so it has been seen.
    final opened = _openedAt;
    if (opened != null &&
        DateTime.now().difference(opened) < const Duration(seconds: 10)) {
      return;
    }
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null && state != AppLifecycleState.resumed) return;
    HapticFeedback.vibrate();
    AppFeedback.news(
      notification['title'] as String? ?? 'DirectBite',
      notification['message'] as String? ?? '',
      onTap: () => _open(notification),
    );
  }

  /// An alert outside the app was tapped.
  Future<void> openFromPhone(Map<String, dynamic> payload) {
    _openedAt = DateTime.now();
    return _open(payload);
  }

  Future<void> _open(Map<String, dynamic> payload) async {
    if (orderIdFrom(payload) != null) return openOrderNotification(payload);
    AppSheets.show(const NotificationsSheet()); // news without an order
  }

  Future<void> markAllRead() async {
    final userId = _userId;
    if (userId == null || unread == 0) return;
    try {
      await Supabase.instance.client
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', userId)
          .eq('is_read', false);
    } catch (_) {
      // Try again next time the list is opened.
    }
  }

  @override
  void onClose() {
    _auth?.cancel();
    _rows?.cancel();
    super.onClose();
  }
}
