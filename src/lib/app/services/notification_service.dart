import 'dart:async';

import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Keeps the customer's notifications up to date.
class NotificationService extends GetxService {
  final items = <Map<String, dynamic>>[].obs;

  StreamSubscription<AuthState>? _auth;
  StreamSubscription<List<Map<String, dynamic>>>? _rows;
  String? _userId;

  int get unread => items.where((n) => n['is_read'] != true).length;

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
    if (userId == null) return;
    _rows = Supabase.instance.client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(30)
        .listen((rows) => items.assignAll(rows), onError: (_) {});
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
