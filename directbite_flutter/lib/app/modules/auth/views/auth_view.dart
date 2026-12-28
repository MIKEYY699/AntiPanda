import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../controllers/auth_controller.dart';

class AuthView extends GetView<AuthController> {
  const AuthView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Obx(() {
                final mode = controller.mode.value;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!controller.openedAfterSignOut)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          onPressed: () => Get.back(),
                          icon: const Icon(Icons.arrow_back_rounded),
                          tooltip: 'Back',
                        ),
                      ),
                    const SizedBox(height: 8),
                    _buildHeader(context, mode),
                    const SizedBox(height: 20),
                    if (!controller.isConfigured) ...[
                      AppCard(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              color: AppColors.warning,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Supabase is not configured. Add your URL and anon key in assets/supabase_config.json, then restart the app.',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: AppColors.mutedForeground,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    AppCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (mode == AuthMode.signIn ||
                              mode == AuthMode.signUp)
                            _AuthTabs(
                              mode: mode,
                              onChanged: controller.setMode,
                            ),
                          if (mode == AuthMode.signIn ||
                              mode == AuthMode.signUp) ...[
                            const SizedBox(height: 18),
                          ],
                          ..._buildFields(context, mode),
                          const SizedBox(height: 18),
                          _SubmitButton(
                            mode: mode,
                            loading: controller.loading.value,
                            onPressed: controller.loading.value
                                ? null
                                : controller.submit,
                          ),
                          const SizedBox(height: 10),
                          _SecondaryActions(mode: mode, controller: controller),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'By continuing, you agree to use DirectBite securely. Your session is managed by Supabase Auth.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.mutedForeground),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, AuthMode mode) {
    final (title, subtitle) = switch (mode) {
      AuthMode.signIn => (
        'Welcome back',
        'Sign in to manage your account and orders.',
      ),
      AuthMode.signUp => (
        'Create your account',
        'Sign up with email to get started.',
      ),
      AuthMode.phone => (
        'Continue with phone',
        'We’ll send a one-time code to your phone number.',
      ),
      AuthMode.otp => (
        'Verify your phone',
        'Enter the code sent to ${controller.lastPhone.value}.',
      ),
      AuthMode.forgot => (
        'Reset password',
        'Enter your email and we’ll send a code.',
      ),
      AuthMode.reset => (
        'Set new password',
        'Enter the code from your email and a new password.',
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(Icons.lock_outline_rounded, color: Colors.white),
        ),
        const SizedBox(height: 16),
        Text(title, style: Theme.of(context).textTheme.displaySmall),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: AppColors.mutedForeground),
        ),
      ],
    );
  }

  List<Widget> _buildFields(BuildContext context, AuthMode mode) {
    switch (mode) {
      case AuthMode.signIn:
        return [
          _label('Email'),
          const SizedBox(height: 6),
          TextField(
            controller: controller.emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              hintText: 'you@example.com',
              prefixIcon: Icon(Icons.mail_outline_rounded),
            ),
          ),
          const SizedBox(height: 14),
          _label('Password'),
          const SizedBox(height: 6),
          Obx(
            () => TextField(
              controller: controller.passwordController,
              obscureText: controller.obscurePassword.value,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => controller.submit(),
              decoration: InputDecoration(
                hintText: 'Your password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  onPressed: controller.togglePassword,
                  icon: Icon(
                    controller.obscurePassword.value
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  tooltip: controller.obscurePassword.value
                      ? 'Show password'
                      : 'Hide password',
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => controller.setMode(AuthMode.forgot),
              child: const Text('Forgot password?'),
            ),
          ),
        ];
      case AuthMode.signUp:
        return [
          _label('Full name'),
          const SizedBox(height: 6),
          TextField(
            controller: controller.nameController,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              hintText: 'Your name',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 14),
          _label('Email'),
          const SizedBox(height: 6),
          TextField(
            controller: controller.emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              hintText: 'you@example.com',
              prefixIcon: Icon(Icons.mail_outline_rounded),
            ),
          ),
          const SizedBox(height: 14),
          _label('Password'),
          const SizedBox(height: 6),
          Obx(
            () => TextField(
              controller: controller.passwordController,
              obscureText: controller.obscurePassword.value,
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => controller.submit(),
              decoration: InputDecoration(
                hintText: 'At least 6 characters',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  onPressed: controller.togglePassword,
                  icon: Icon(
                    controller.obscurePassword.value
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  tooltip: controller.obscurePassword.value
                      ? 'Show password'
                      : 'Hide password',
                ),
              ),
            ),
          ),
        ];
      case AuthMode.phone:
        return [
          _label('Phone number'),
          const SizedBox(height: 6),
          TextField(
            controller: controller.phoneController,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => controller.submit(),
            decoration: const InputDecoration(
              hintText: '+92 300 1234567',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Include your country code. We will send a one-time code by SMS.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.mutedForeground),
          ),
        ];
      case AuthMode.otp:
        return [
          _label('One-time code'),
          const SizedBox(height: 6),
          TextField(
            controller: controller.otpController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => controller.submit(),
            decoration: const InputDecoration(
              hintText: 'Enter 6-digit code',
              prefixIcon: Icon(Icons.password_rounded),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Didn’t get it? Check the number and try again.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.mutedForeground),
          ),
        ];
      case AuthMode.reset:
        return [
          _label('Code from email'),
          const SizedBox(height: 6),
          TextField(
            controller: controller.otpController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              hintText: 'Enter the code',
              prefixIcon: Icon(Icons.password_rounded),
            ),
          ),
          const SizedBox(height: 14),
          _label('New password'),
          const SizedBox(height: 6),
          Obx(
            () => TextField(
              controller: controller.passwordController,
              obscureText: controller.obscurePassword.value,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => controller.submit(),
              decoration: InputDecoration(
                hintText: 'At least 6 characters',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  onPressed: controller.togglePassword,
                  icon: Icon(
                    controller.obscurePassword.value
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
            ),
          ),
        ];
      case AuthMode.forgot:
        return [
          _label('Email'),
          const SizedBox(height: 6),
          TextField(
            controller: controller.emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => controller.submit(),
            decoration: const InputDecoration(
              hintText: 'you@example.com',
              prefixIcon: Icon(Icons.mail_outline_rounded),
            ),
          ),
        ];
    }
  }

  Widget _label(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: AppColors.foreground,
      ),
    );
  }
}

class _AuthTabs extends StatelessWidget {
  const _AuthTabs({required this.mode, required this.onChanged});

  final AuthMode mode;
  final ValueChanged<AuthMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.muted,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _tab(
            'Sign in',
            mode == AuthMode.signIn,
            () => onChanged(AuthMode.signIn),
          ),
          _tab(
            'Create account',
            mode == AuthMode.signUp,
            () => onChanged(AuthMode.signUp),
          ),
        ],
      ),
    );
  }

  Widget _tab(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.card : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: AppColors.shadow,
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: selected
                  ? AppColors.foreground
                  : AppColors.mutedForeground,
            ),
          ),
        ),
      ),
    );
  }
}

class _SubmitButton extends StatelessWidget {
  const _SubmitButton({
    required this.mode,
    required this.loading,
    required this.onPressed,
  });

  final AuthMode mode;
  final bool loading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final label = switch (mode) {
      AuthMode.signIn => 'Sign in',
      AuthMode.signUp => 'Create account',
      AuthMode.phone => 'Send code',
      AuthMode.otp => 'Verify code',
      AuthMode.forgot => 'Send code',
      AuthMode.reset => 'Change password',
    };
    final loadingLabel = switch (mode) {
      AuthMode.signIn => 'Signing in…',
      AuthMode.signUp => 'Creating account…',
      AuthMode.phone || AuthMode.forgot => 'Sending code…',
      AuthMode.otp => 'Verifying code…',
      AuthMode.reset => 'Updating password…',
    };

    return FilledButton(
      onPressed: onPressed,
      child: loading
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 10),
                Text(loadingLabel),
              ],
            )
          : Text(label),
    );
  }
}

class _SecondaryActions extends StatelessWidget {
  const _SecondaryActions({required this.mode, required this.controller});

  final AuthMode mode;
  final AuthController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (mode == AuthMode.signIn || mode == AuthMode.signUp) ...[
          Row(
            children: [
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  'or',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.mutedForeground),
                ),
              ),
              const Expanded(child: Divider()),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: controller.loading.value
                ? null
                : () => controller.setMode(AuthMode.phone),
            icon: const Icon(Icons.phone_outlined, size: 18),
            label: const Text('Continue with phone number'),
          ),
        ],
        if (mode == AuthMode.phone) ...[
          TextButton(
            onPressed: controller.loading.value
                ? null
                : () => controller.setMode(AuthMode.signIn),
            child: const Text('Use email instead'),
          ),
        ],
        if (mode == AuthMode.otp) ...[
          TextButton(
            onPressed: controller.loading.value
                ? null
                : () => controller.setMode(AuthMode.phone),
            child: const Text('Change phone number'),
          ),
        ],
        if (mode == AuthMode.forgot || mode == AuthMode.reset) ...[
          TextButton(
            onPressed: controller.loading.value
                ? null
                : () => controller.setMode(AuthMode.signIn),
            child: const Text('Back to sign in'),
          ),
        ],
      ],
    );
  }
}
