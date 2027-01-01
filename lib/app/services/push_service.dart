import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'notification_service.dart';
import 'phone_registration.dart';

/// Saves this phone's "address" (token) so alerts can be sent to it.
class PushService {
  static StreamSubscription<RemoteMessage>? _openedMessageSubscription;

  static Future<void> start() async {
    if (kIsWeb) return;
    try {
      await Firebase.initializeApp();
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      final client = Supabase.instance.client;
      _openedMessageSubscription ??= FirebaseMessaging.onMessageOpenedApp
          .listen(
            _openFromMessage,
            onError: (Object error) =>
                debugPrint('Notification tap failed: $error'),
          );
      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) _openFromMessage(initialMessage);

      final phone = PhoneRegistration(
        userId: () => client.auth.currentUser?.id,
        getToken: messaging.getToken,
        deleteToken: messaging.deleteToken,
        sendToken: (token) async {
          await client.rpc('save_device_token', params: {'p_token': token});
          debugPrint('Phone registered for alerts');
        },
      );
      client.auth.onAuthStateChange.listen(
        (state) => state.event == AuthChangeEvent.signedOut
            ? phone.forget()
            : phone.save(),
        onError: (_) {},
      );
      messaging.onTokenRefresh.listen((_) => phone.save());
      await phone.save();
    } catch (e) {
      debugPrint('Push setup failed: $e');
    }
  }

  static void _openFromMessage(RemoteMessage message) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!Get.isRegistered<NotificationService>()) return;
      Get.find<NotificationService>().openFromPhone(message.data);
    });
    WidgetsBinding.instance.scheduleFrame();
  }
}
