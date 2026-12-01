import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../auth/data/auth_repository.dart' show analyticsServiceProvider;
import '../../auth/presentation/auth_controller.dart';

/// Brand reveal + async routing decisions. Deliberately short (docs/04:
/// motion is purposeful) — 900 ms then route.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  static const _onboardingKey = 'wv.onboarding_done';

  @override
  void initState() {
    super.initState();
    _controller.forward();
    Future<void>.delayed(const Duration(milliseconds: 950), _route);
  }

  Future<void> _route() async {
    if (!mounted) return;
    final auth = ref.read(authControllerProvider);
    final prefs = ref.read(sharedPreferencesProvider);
    ref.read(analyticsServiceProvider).logEvent('app_open');

    if (auth.isAuthenticated) {
      context.go('/home');
      return;
    }
    final onboardingDone = prefs.getBool(_onboardingKey) ?? false;
    context.go(onboardingDone ? '/sign-in' : '/onboarding');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      body: Center(
        child: FadeTransition(
          opacity: CurvedAnimation(parent: _controller, curve: Curves.easeOut),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1).animate(
              CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const BrandMark(size: 72),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'WarrantyVault',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Your purchases. Your warranties. One secure place.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Exposed for the onboarding completion flag (single source of truth).
Future<void> markOnboardingDone(SharedPreferences prefs) =>
    prefs.setBool(_onboardingDoneKey, true);

const _onboardingDoneKey = 'wv.onboarding_done';
