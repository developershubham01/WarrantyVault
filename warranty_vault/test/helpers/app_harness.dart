import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:warranty_vault/app/app.dart';
import 'package:warranty_vault/app/theme/app_theme.dart';
import 'package:warranty_vault/core/database/app_database.dart';
import 'package:warranty_vault/core/database/database_provider.dart';
import 'package:warranty_vault/features/auth/presentation/auth_controller.dart';
import 'package:warranty_vault/shared/models/product.dart';

/// Test harness: real app code with an in-memory database and a guest
/// session. Platform channels degrade gracefully (see services).
class AppHarness {
  AppHarness._(this.container, this.db, this.prefs);

  final ProviderContainer container;
  final AppDatabase db;
  final SharedPreferences prefs;

  static Future<AppHarness> create({bool guest = true}) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    if (guest) await prefs.setBool('wv.guest_mode', true);

    final db = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appDatabaseProvider.overrideWithValue(db),
      ],
    );
    return AppHarness._(container, db, prefs);
  }

  void dispose() {
    container.dispose();
    db.close();
  }

  Widget buildApp() => UncontrolledProviderScope(
    container: container,
    child: const WarrantyVaultApp(),
  );

  Widget buildScreen(Widget screen, {ThemeMode mode = ThemeMode.light}) =>
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: mode,
          home: screen,
        ),
      );
}

/// Seeds realistic demo data directly into the local database.
/// (Test fixture only — production paths never create fake data, docs 14 #13.)
extension AppHarnessSeed on AppHarness {
  Future<void> seedProducts() async {
    final now = DateTime.now().toUtc();
    const userId = 'local-guest';

    Future<void> insert(Product p) =>
        db.into(db.productRows).insert(productToRow(p, pendingSync: false));

    await insert(
      Product(
        id: 'fridge',
        userId: userId,
        name: 'LG Refrigerator 260L',
        category: 'appliances',
        brand: 'LG',
        modelNumber: 'GL-B262TPZY',
        serialNumber: 'SN-9921-XJ',
        purchaseDate: DateTime.now().subtract(const Duration(days: 200)),
        purchasePrice: 26490,
        currency: 'INR',
        sellerName: 'Croma, Koramangala',
        warrantyStartDate: DateTime.now().subtract(const Duration(days: 200)),
        warrantyEndDate: DateTime.now().add(const Duration(days: 12)),
        warrantyType: 'manufacturer',
        notes: 'Includes free installation. Keep the energy sticker.',
        datesConfirmed: true,
        createdAt: now.subtract(const Duration(days: 200)),
        updatedAt: now,
      ),
    );

    await insert(
      Product(
        id: 'laptop',
        userId: userId,
        name: 'MacBook Air M3',
        category: 'computers',
        brand: 'Apple',
        modelNumber: 'MRXN3HN/A',
        serialNumber: 'C02XK1YZHV29',
        purchaseDate: DateTime.now().subtract(const Duration(days: 420)),
        purchasePrice: 114900,
        currency: 'INR',
        sellerName: 'Apple BKC',
        warrantyStartDate: DateTime.now().subtract(const Duration(days: 420)),
        warrantyEndDate: DateTime.now().subtract(const Duration(days: 55)),
        warrantyType: 'manufacturer',
        datesConfirmed: true,
        createdAt: now.subtract(const Duration(days: 420)),
        updatedAt: now,
      ),
    );

    await insert(
      Product(
        id: 'earbuds',
        userId: userId,
        name: 'Samsung Galaxy Buds 3 Pro',
        category: 'mobile',
        brand: 'Samsung',
        modelNumber: 'SM-R630',
        purchaseDate: DateTime.now().subtract(const Duration(days: 30)),
        purchasePrice: 15999,
        currency: 'INR',
        sellerName: 'Samsung.com',
        warrantyStartDate: DateTime.now().subtract(const Duration(days: 30)),
        warrantyEndDate: DateTime.now().add(const Duration(days: 335)),
        warrantyType: 'seller',
        datesConfirmed: true,
        createdAt: now.subtract(const Duration(days: 30)),
        updatedAt: now,
      ),
    );

    await insert(
      Product(
        id: 'kettle',
        userId: userId,
        name: 'Prestige Electric Kettle',
        category: 'appliances',
        brand: 'Prestige',
        purchasePrice: 1099,
        currency: 'INR',
        datesConfirmed: true,
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: now,
      ),
    );
  }
}

/// Pumps the harness app through its real routing (splash decides).
Future<void> pumpApp(
  WidgetTester tester,
  AppHarness harness, {
  Duration settle = const Duration(milliseconds: 1600),
}) async {
  await tester.pumpWidget(harness.buildApp());
  // Splash animates ~900ms, then routes onward.
  await tester.pump(settle);
  await tester.pump(const Duration(milliseconds: 200));
}
