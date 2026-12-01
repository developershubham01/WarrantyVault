import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/google_icon.dart';
import '../../../../core/widgets/wv_button.dart';
import '../../../../core/widgets/wv_text_field.dart';
import '../../../../core/utils/validators.dart';
import '../auth_controller.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _googleBusy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_password.text != _confirm.text) {
      WvSnackbar.error(context, 'Passwords do not match.');
      return;
    }
    setState(() => _busy = true);
    final error = await ref
        .read(authControllerProvider.notifier)
        .signUp(_email.text.trim(), _password.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      WvSnackbar.error(context, error);
      return;
    }
    if (AppConfig.cloudConfigured) {
      WvSnackbar.show(
        context,
        'Account created. Check your inbox to confirm your email.',
        icon: Icons.mark_email_read_outlined,
      );
    }
    context.go('/home');
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _googleBusy = true);
    final error = await ref
        .read(authControllerProvider.notifier)
        .signInWithGoogle();
    if (!mounted) return;
    setState(() => _googleBusy = false);
    if (error != null) {
      WvSnackbar.error(context, error);
      return;
    }
    if (ref.read(authControllerProvider).isAuthenticated) {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.page,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Create your vault',
                  style: AppTypography.display(c.textPrimary),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Private by default. Only you can see your records.',
                  style: AppTypography.body(c.textSecondary),
                ),
                const SizedBox(height: AppSpacing.xxxl),
                WvButton(
                  label: 'Sign up with Google',
                  variant: WvButtonVariant.outlined,
                  leading: const GoogleIcon(size: 20),
                  isLoading: _googleBusy,
                  onPressed: _signInWithGoogle,
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(child: Divider(color: c.border)),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      child: Text(
                        'or with email',
                        style: AppTypography.caption(c.textSecondary),
                      ),
                    ),
                    Expanded(child: Divider(color: c.border)),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                WvTextField(
                  controller: _email,
                  label: 'Email',
                  hint: 'you@example.com',
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.next,
                  validator: Validators.email,
                ),
                const SizedBox(height: AppSpacing.lg),
                WvTextField(
                  controller: _password,
                  label: 'Password',
                  hint: 'At least 8 characters',
                  obscureText: true,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: Validators.password,
                ),
                const SizedBox(height: AppSpacing.lg),
                WvTextField(
                  controller: _confirm,
                  label: 'Confirm password',
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Repeat your password' : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                  child: Text(
                    'By creating an account you agree to our Terms and confirm you '
                    'have read the Privacy Policy.',
                    style: AppTypography.caption(c.textSecondary),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                WvButton(
                  label: 'Create account',
                  isLoading: _busy,
                  onPressed: _submit,
                ),
                const SizedBox(height: AppSpacing.md),
                WvButton(
                  label: 'I already have an account',
                  variant: WvButtonVariant.outlined,
                  onPressed: () => context.pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
