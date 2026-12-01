import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/app_config.dart';
import 'features/auth/presentation/auth_controller.dart';

/// One-time app bootstrap: binding, config validation, platform services.
Future<ProviderContainer> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppConfig.validate();

  final prefs = await SharedPreferences.getInstance();

  if (AppConfig.cloudConfigured) {
    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabaseAnonKey,
        authOptions: FlutterAuthClientOptions(authFlowType: AuthFlowType.pkce),
      );
    } catch (e) {
      // A duplicated initialize call in hot restart is benign.
      debugPrint('[bootstrap] Supabase initialize: $e');
    }
  }

  // Prefs are loaded before runApp, so the ThemeController resolves the
  // persisted mode synchronously on the first frame — no theme flash.
  return ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
}
