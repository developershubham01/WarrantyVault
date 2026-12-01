import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/widgets/brand_mark.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/google_icon.dart';
import '../../../../core/widgets/wv_button.dart';
import '../../../../core/widgets/wv_text_field.dart';
import '../../../../core/utils/validators.dart';
import '../auth_controller.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _googleBusy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    final error = await ref
        .read(authControllerProvider.notifier)
        .signIn(_email.text.trim(), _password.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      WvSnackbar.error(context, error);
      return;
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
                const Align(
                  alignment: Alignment.centerLeft,
                  child: BrandMark(size: 48),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Welcome back',
                  style: AppTypography.display(c.textPrimary),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Sign in to reach your vault from any device.',
                  style: AppTypography.body(c.textSecondary),
                ),
                const SizedBox(height: AppSpacing.xxxl),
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
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Enter your password' : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => context.push('/forgot-password'),
                    child: const Text('Forgot password?'),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                WvButton(
                  label: 'Sign in',
                  isLoading: _busy,
                  onPressed: _submit,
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
                        'or',
                        style: AppTypography.caption(c.textSecondary),
                      ),
                    ),
                    Expanded(child: Divider(color: c.border)),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                WvButton(
                  label: 'Continue with Google',
                  variant: WvButtonVariant.outlined,
                  leading: const GoogleIcon(size: 20),
                  isLoading: _googleBusy,
                  onPressed: _signInWithGoogle,
                ),
                const SizedBox(height: AppSpacing.md),
                WvButton(
                  label: 'Create an account',
                  variant: WvButtonVariant.subtle,
                  onPressed: () => context.push('/sign-up'),
                ),
                if (AppConfig.demoModeEnabled) ...[
                  const SizedBox(height: AppSpacing.xxxl),
                  TextButton(
                    onPressed: () async {
                      await ref
                          .read(authControllerProvider.notifier)
                          .enterGuestMode();
                      if (context.mounted) context.go('/home');
                    },
                    child: const Text('Continue without an account'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
