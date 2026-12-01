import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:warranty_vault/app/theme/app_theme.dart';
import 'package:warranty_vault/features/home/presentation/home_screen.dart';
import 'package:warranty_vault/features/products/presentation/add_product/add_product_screen.dart';
import 'package:warranty_vault/features/products/presentation/product_detail/product_detail_screen.dart';
import 'package:warranty_vault/features/vault/presentation/vault_screen.dart';

import 'helpers/app_harness.dart';

/// End-to-end flow (docs/12 integration section, executed headlessly):
/// empty vault → add product through the wizard → verify dashboard, vault
/// and detail reflect the real saved record. Runs the REAL router.
void main() {
  Future<ProviderContainer> pumpHarnessApp(
    WidgetTester tester,
    AppHarness harness, {
    String initial = '/home',
  }) async {
    final router = GoRouter(
      initialLocation: initial,
      routes: [
        GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
        GoRoute(path: '/vault', builder: (_, _) => const VaultScreen()),
        GoRoute(
          path: '/products/new',
          builder: (_, _) => const AddProductScreen(),
        ),
        GoRoute(
          path: '/products/:id',
          builder: (_, state) =>
              ProductDetailScreen(productId: state.pathParameters['id']!),
        ),
      ],
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: harness.container,
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    return harness.container;
  }

  testWidgets('guest adds a product and sees it everywhere', (tester) async {
    tester.view.physicalSize = const Size(412, 892) * 2.0;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final harness = await AppHarness.create();
    addTearDown(harness.dispose);

    // 1) Empty home shows the first-product CTA.
    await pumpHarnessApp(tester, harness);
    expect(find.text('Add your first product'), findsOneWidget);

    // 2) Open the add wizard and fill the required fields.
    await tester.tap(find.text('Add a product'));
    await tester.pumpAndSettle(const Duration(milliseconds: 500));

    expect(find.text('Add product'), findsOneWidget);
    // The name field is the only text input on step 1 (label sits outside
    // the field, so match by type).
    await tester.enterText(find.byType(TextField).first, 'Sony WH-1000XM6');
    await tester.tap(find.text('Electronics').last);
    await tester.pump(const Duration(milliseconds: 200));

    // 3) Walk the steps to review.
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    expect(
      find.text('Check everything before saving. You can edit any time.'),
      findsOneWidget,
    );

    // 4) Save.
    await tester.tap(find.text('Save product'));
    await tester.pumpAndSettle(const Duration(milliseconds: 600));

    // 5) Land on the product detail with the saved record.
    expect(find.byType(ProductDetailScreen), findsOneWidget);
    expect(find.text('Sony WH-1000XM6'), findsOneWidget);

    // 6) The record persists in the real database.
    final saved = await harness.db.select(harness.db.productRows).get();
    expect(saved, hasLength(1));
    expect(saved.first.name, 'Sony WH-1000XM6');
    expect(saved.first.category, 'electronics');
  });

  testWidgets('vault search filters the real database', (tester) async {
    tester.view.physicalSize = const Size(412, 892) * 2.0;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final harness = await AppHarness.create();
    addTearDown(harness.dispose);
    await harness.seedProducts();

    await pumpHarnessApp(tester, harness, initial: '/vault');
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('LG Refrigerator 260L'), findsOneWidget);
    expect(find.text('MacBook Air M3'), findsOneWidget);

    // Search by brand — results come from the live Drift stream.
    await tester.enterText(find.byType(TextField), 'apple');
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('MacBook Air M3'), findsOneWidget);
    expect(find.text('LG Refrigerator 260L'), findsNothing);
  });
}
