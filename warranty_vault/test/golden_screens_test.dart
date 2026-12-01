import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:warranty_vault/features/home/presentation/home_screen.dart';
import 'package:warranty_vault/features/onboarding/presentation/onboarding_screen.dart';
import 'package:warranty_vault/features/products/presentation/add_product/add_product_screen.dart';
import 'package:warranty_vault/features/products/presentation/product_detail/product_detail_screen.dart';
import 'package:warranty_vault/features/subscription/presentation/paywall_screen.dart';
import 'package:warranty_vault/features/vault/presentation/vault_screen.dart';

import 'helpers/app_harness.dart';

/// Renders the real screens through the real Flutter engine and captures
/// pixel screenshots (goldens). Generated with:
///   flutter test --update-goldens test/golden_screens_test.dart
void main() {
  const surface = Size(412, 892); // modern Android phone, ~2.75 dp/mm

  Future<void> capture(
    WidgetTester tester,
    AppHarness harness,
    Widget screen, {
    String name = 'screen',
    ThemeMode mode = ThemeMode.light,
    List<Future<void> Function()> seed = const [],
  }) async {
    tester.view.physicalSize = surface * 2.0; // logical 412x892 at DPR 2
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    for (final s in seed) {
      await s();
    }

    await tester.pumpWidget(harness.buildScreen(screen, mode: mode));
    await tester.pump(const Duration(milliseconds: 420));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
    // Unmount first so stream queries close, then flush the zero-duration
    // teardown timers drift schedules, then dispose the container.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 5));
    harness.dispose();
    await tester.pump(const Duration(milliseconds: 5));
  }

  testWidgets('onboarding', (tester) async {
    final harness = await AppHarness.create(guest: false);
    await capture(
      tester,
      harness,
      const OnboardingScreen(),
      name: '01_onboarding',
    );
  });

  testWidgets('home — empty state', (tester) async {
    final harness = await AppHarness.create();
    await capture(tester, harness, const HomeScreen(), name: '02_home_empty');
  });

  testWidgets('home — populated dashboard', (tester) async {
    final harness = await AppHarness.create();
    await capture(
      tester,
      harness,
      const HomeScreen(),
      name: '03_home_dashboard',
      seed: [harness.seedProducts],
    );
  });

  testWidgets('vault — populated with filters', (tester) async {
    final harness = await AppHarness.create();
    await capture(
      tester,
      harness,
      const VaultScreen(),
      name: '04_vault',
      seed: [harness.seedProducts],
    );
  });

  testWidgets('product detail', (tester) async {
    final harness = await AppHarness.create();
    await capture(
      tester,
      harness,
      const ProductDetailScreen(productId: 'fridge'),
      name: '05_product_detail',
      seed: [harness.seedProducts],
    );
  });

  testWidgets('add product wizard', (tester) async {
    final harness = await AppHarness.create();
    await capture(
      tester,
      harness,
      const AddProductScreen(),
      name: '06_add_product',
    );
  });

  testWidgets('paywall', (tester) async {
    final harness = await AppHarness.create();
    await capture(tester, harness, const PaywallScreen(), name: '07_paywall');
  });

  testWidgets('home — dark mode', (tester) async {
    final harness = await AppHarness.create();
    await capture(
      tester,
      harness,
      const HomeScreen(),
      name: '08_home_dark',
      mode: ThemeMode.dark,
      seed: [harness.seedProducts],
    );
  });

  testWidgets('vault — dark mode', (tester) async {
    final harness = await AppHarness.create();
    await capture(
      tester,
      harness,
      const VaultScreen(),
      name: '09_vault_dark',
      mode: ThemeMode.dark,
      seed: [harness.seedProducts],
    );
  });
}
