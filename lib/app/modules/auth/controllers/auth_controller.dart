import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/app_feedback.dart';
import '../../../routes/app_routes.dart';
import '../../../services/auth_service.dart';

enum AuthMode { signIn, signUp, phone, otp, forgot, reset }

class AuthController extends GetxController {
  final AuthService _auth = Get.find<AuthService>();

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final phoneController = TextEditingController();
  final otpController = TextEditingController();

  final Rx<AuthMode> mode = AuthMode.signIn.obs;
  final RxBool loading = false.obs;
  final RxBool obscurePassword = true.obs;
  final RxString lastPhone = ''.obs;

  // The email that asked for a reset, and whether its code was accepted
  String _resetEmail = '';
  bool _codeAccepted = false;

  bool get isConfigured => _auth.isConfigured;

  bool get openedAfterSignOut {
    final arguments = Get.arguments;
    return arguments is Map && arguments['signedOut'] == true;
  }

  @override
  void onClose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    phoneController.dispose();
    otpController.dispose();
    super.onClose();
  }

  void setMode(AuthMode value) {
    if (loading.value) return;
    mode.value = value;
  }

  void togglePassword() => obscurePassword.toggle();

  Future<void> submit() async {
    switch (mode.value) {
      case AuthMode.signIn:
        await _signInEmail();
        break;
      case AuthMode.signUp:
        await _signUpEmail();
        break;
      case AuthMode.phone:
        await _sendPhoneOtp();
        break;
      case AuthMode.otp:
        await _verifyOtp();
        break;
      case AuthMode.forgot:
        await _forgotPassword();
        break;
      case AuthMode.reset:
        await _resetPassword();
        break;
    }
  }

  Future<void> _signInEmail() async {
    final email = emailController.text.trim();
    final password = passwordController.text;
    if (!_isValidEmail(email)) {
      AppFeedback.error('Enter a valid email address.');
      return;
    }
    if (password.length < 6) {
      AppFeedback.error('Password must be at least 6 characters.');
      return;
    }
    await _run(() async {
      await _auth.signInWithEmail(email: email, password: password);
      _completeAuthentication('Signed in successfully.');
    });
  }

  Future<void> _signUpEmail() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    if (name.length < 2) {
      AppFeedback.error('Enter your name.');
      return;
    }
    if (!_isValidEmail(email)) {
      AppFeedback.error('Enter a valid email address.');
      return;
    }
    if (password.length < 8) {
      AppFeedback.error('Password must be at least 8 characters.');
      return;
    }
    await _run(() async {
      await _auth.signUpWithEmail(name: name, email: email, password: password);
      final signedIn = _auth.isSignedIn;
      if (signedIn) {
        _completeAuthentication('Account created. Welcome to DirectBite!');
      } else {
        AppFeedback.success(
          'Account created. Check your email to confirm, then sign in.',
        );
        mode.value = AuthMode.signIn;
      }
    });
  }

  Future<void> _sendPhoneOtp() async {
    final phone = _normalizePhone(phoneController.text);
    if (!_isValidPhone(phone)) {
      AppFeedback.error(
        'Enter a valid phone number with country code (e.g. +92...).',
      );
      return;
    }
    await _run(() async {
      await _auth.signInWithPhoneOtp(phone: phone);
      lastPhone.value = phone;
      otpController.clear();
      mode.value = AuthMode.otp;
      AppFeedback.success('OTP sent to $phone.');
    });
  }

  Future<void> _verifyOtp() async {
    final phone = lastPhone.value.trim();
    final token = otpController.text.trim();
    if (token.length < 4) {
      AppFeedback.error('Enter the OTP code you received.');
      return;
    }
    await _run(() async {
      await _auth.verifyPhoneOtp(phone: phone, token: token);
      _completeAuthentication('Phone verified. You are signed in.');
    });
  }

  Future<void> _forgotPassword() async {
    final email = emailController.text.trim();
    if (!_isValidEmail(email)) {
      AppFeedback.error('Enter your email address to reset password.');
      return;
    }
    await _run(() async {
      await _auth.sendPasswordReset(email);
      _resetEmail = email;
      _codeAccepted = false;
      otpController.clear();
      passwordController.clear();
      AppFeedback.success('Code sent. Check your email.');
      mode.value = AuthMode.reset;
    });
  }

  Future<void> _resetPassword() async {
    final code = otpController.text.trim();
    final password = passwordController.text;
    if (!_codeAccepted && code.length < 6) {
      AppFeedback.error('Enter the code from your email.');
      return;
    }
    if (password.length < 8) {
      AppFeedback.error('Password must be at least 8 characters.');
      return;
    }
    await _run(() async {
      // A code works only once, so do not check it again after it passes
      if (!_codeAccepted) {
        await _auth.verifyResetCode(email: _resetEmail, code: code);
        _codeAccepted = true;
      }
      await _auth.setNewPassword(password);
      _completeAuthentication('Password changed. You are signed in.');
    });
  }

  void _completeAuthentication(String successMessage) {
    if (openedAfterSignOut) {
      Get.offAllNamed(AppRoutes.home);
    } else {
      Get.back(result: true);
    }
    AppFeedback.success(successMessage);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (loading.value) return;
    loading.value = true;
    try {
      await action();
    } on AuthException catch (e) {
      AppFeedback.error(_friendlyAuthMessage(e.message));
    } catch (e) {
      AppFeedback.error(_friendlyAuthMessage(e.toString()));
    } finally {
      loading.value = false;
    }
  }

  bool _isValidEmail(String value) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);

  bool _isValidPhone(String value) =>
      RegExp(r'^\+[0-9]{8,15}$').hasMatch(value);

  String _normalizePhone(String value) {
    final compact = value.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (compact.startsWith('00')) return '+${compact.substring(2)}';
    return compact;
  }

  String _friendlyAuthMessage(String raw) {
    final msg = raw.replaceAll('Exception:', '').trim();
    final lower = msg.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Incorrect email or password.';
    }
    if (lower.contains('user already registered')) {
      return 'An account with this email already exists. Try signing in.';
    }
    if (lower.contains('password should be at least')) {
      return 'Password is too short. Use at least 8 characters.';
    }
    if (lower.contains('otp') && lower.contains('expired')) {
      return 'This code expired. Request a new one.';
    }
    if (lower.contains('invalid otp') ||
        lower.contains('token has expired') ||
        lower.contains('token is invalid')) {
      return 'Invalid or expired code. Please try again.';
    }
    if (lower.contains('network') ||
        lower.contains('socket') ||
        lower.contains('failed host lookup')) {
      return 'Network error. Check your connection and try again.';
    }
    if (lower.contains('rate limit')) {
      return 'Too many attempts. Please wait a moment and try again.';
    }
    if (msg.isEmpty) return 'Something went wrong. Please try again.';
    return msg;
  }
}
