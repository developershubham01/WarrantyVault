import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/config/app_config.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../core/widgets/wv_button.dart';
import '../../auth/presentation/auth_controller.dart';

/// Value proposition slides (docs/03): skippable, no forced registration.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _page = 0;

  static const _slides = [
    _Slide(
      icon: Icons.inventory_2_outlined,
      title: 'Everything you own,\nin one calm vault',
      message:
          'Store invoices, warranty cards, serial numbers and purchase details — '
          'find any of it in seconds, not drawers.',
    ),
    _Slide(
      icon: Icons.notifications_active_outlined,
      title: 'Never miss\na warranty again',
      message:
          'Gentle reminders 30 days, 7 days and 1 day before coverage ends — '
          'plus an in-app activity feed you can always trust.',
    ),
    _Slide(
      icon: Icons.camera_alt_outlined,
      title: 'Snap a receipt.\nWe do the typing.',
      message:
          'Scan a receipt and WarrantyVault suggests the details. '
          'You confirm every field — nothing is saved without your say-so.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish({required bool toSignIn}) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool('wv.onboarding_done', true);
    if (!mounted) return;
    context.go(toSignIn ? '/sign-in' : '/sign-in');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        actions: [
          if (_page < _slides.length - 1)
            TextButton(
              onPressed: () => _finish(toSignIn: true),
              child: const Text('Skip'),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) {
                  final slide = _slides[i];
                  return Padding(
                    padding: AppSpacing.page,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            color: c.accentSoft,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(slide.icon, size: 40, color: c.accent),
                        ),
                        const SizedBox(height: AppSpacing.xxxl),
                        Text(
                          slide.title,
                          textAlign: TextAlign.center,
                          style: AppTypography.display(c.textPrimary)
                              .copyWith(fontSize: 27),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          slide.message,
                          textAlign: TextAlign.center,
                          style: AppTypography.body(c.textSecondary),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _slides.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _page ? 22 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: i == _page ? c.accent : c.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: Column(
                children: [
                  WvButton(
                    label: _page == _slides.length - 1
                        ? 'Create an account'
                        : 'Continue',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: () {
                      if (_page == _slides.length - 1) {
                        _finish(toSignIn: true);
                      } else {
                        _pageController.nextPage(
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                        );
                      }
                    },
                  ),
                  if (AppConfig.demoModeEnabled) ...[
                    const SizedBox(height: AppSpacing.md),
                    WvButton(
                      label: 'Explore without an account',
                      variant: WvButtonVariant.subtle,
                      onPressed: () async {
                        await ref
                            .read(authControllerProvider.notifier)
                            .enterGuestMode();
                        if (context.mounted) context.go('/home');
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Slide {
  const _Slide({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;
}
