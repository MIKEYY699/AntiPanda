import 'dart:async';

import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService extends GetxService {
  final Rxn<User> user = Rxn<User>();
  final RxBool ready = false.obs;

  StreamSubscription<AuthState>? _sub;

  SupabaseClient? get _client {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  bool get isConfigured => _client != null;
  bool get isSignedIn => user.value != null;

  /// Ordered without signing up: the app made a nameless login for the order.
  bool get isGuest => user.value?.isAnonymous ?? false;

  String get displayName {
    final u = user.value;
    if (u == null) return '';
    final meta = u.userMetadata ?? const <String, dynamic>{};
    final name = (meta['full_name'] ?? meta['name'] ?? '').toString().trim();
    if (name.isNotEmpty) return name;
    final email = u.email?.trim() ?? '';
    if (email.isNotEmpty) return email.split('@').first;
    final phone = u.phone?.trim() ?? '';
    if (phone.isNotEmpty) return phone;
    return 'Account';
  }

  String get contactLabel {
    final u = user.value;
    if (u == null) return '';
    final email = u.email?.trim() ?? '';
    if (email.isNotEmpty) return email;
    return u.phone?.trim() ?? '';
  }

  @override
  void onInit() {
    super.onInit();
    final client = _client;
    if (client == null) {
      ready.value = true;
      return;
    }
    user.value = client.auth.currentUser;
    _sub = client.auth.onAuthStateChange.listen((data) {
      user.value = data.session?.user;
      ready.value = true;
    });
    ready.value = true;
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final client = _requireClient();
    await client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final client = _requireClient();
    await client.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': name},
    );
  }

  Future<void> sendPasswordReset(String email) async {
    final client = _requireClient();
    await client.auth.resetPasswordForEmail(email);
  }

  /// Checks the code from the reset email. This also signs the user in.
  Future<void> verifyResetCode({
    required String email,
    required String code,
  }) async {
    final client = _requireClient();
    await client.auth.verifyOTP(
      email: email,
      token: code,
      type: OtpType.recovery,
    );
  }

  Future<void> setNewPassword(String password) async {
    final client = _requireClient();
    await client.auth.updateUser(UserAttributes(password: password));
  }

  Future<void> signInWithPhoneOtp({required String phone}) async {
    final client = _requireClient();
    await client.auth.signInWithOtp(phone: phone);
  }

  Future<void> verifyPhoneOtp({
    required String phone,
    required String token,
  }) async {
    final client = _requireClient();
    await client.auth.verifyOTP(
      phone: phone,
      token: token,
      type: OtpType.sms,
    );
  }

  Future<void> signOut() async {
    final client = _requireClient();
    try {
      await client.auth.signOut();
    } catch (_) {
      // Without internet the phone is still signed out; only the server call fails.
      if (client.auth.currentSession != null) rethrow;
    }
  }

  Future<void> deleteAccount() async {
    final client = _requireClient();
    await client.rpc('delete_my_account');
  }

  SupabaseClient _requireClient() {
    final client = _client;
    if (client == null) {
      throw const AuthException(
        'Supabase is not configured. Add your Supabase URL and anon key to assets/supabase_config.json.',
      );
    }
    return client;
  }
}
