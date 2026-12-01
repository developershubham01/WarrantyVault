/// Build-time configuration for WarrantyVault.
///
/// Values are supplied via `--dart-define` at build/run time. Only public
/// client configuration (Supabase URL + anon/publishable key) belongs here.
/// Service-role keys, FCM server credentials and payment secrets must NEVER
/// be added to this file or passed to the app (docs/09, docs/15).
class AppConfig {
  const AppConfig._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  /// Guest/demo mode is a product decision (docs/02.A): enabled by default so
  /// the app is reviewable without a backend, can be disabled per flavor.
  static const bool demoModeEnabled = const bool.fromEnvironment(
    'ENABLE_DEMO_MODE',
    defaultValue: true,
  );

  /// Deep-link scheme used by notification taps and OAuth redirects.
  static const String oauthScheme = String.fromEnvironment(
    'OAUTH_SCHEME',
    defaultValue: 'warrantyvault',
  );

  /// In-app purchase product identifiers (store console must match).
  static const String plusMonthlyId = String.fromEnvironment(
    'IAP_PLUS_MONTHLY',
    defaultValue: 'wv_plus_monthly',
  );
  static const String plusYearlyId = String.fromEnvironment(
    'IAP_PLUS_YEARLY',
    defaultValue: 'wv_plus_yearly',
  );

  /// Google OAuth Client ID
  static const String googleClientId = String.fromEnvironment(
    'GOOGLE_CLIENT_ID',
    defaultValue:
        '941698206505-261fbftt29q7utvtj2fo1chctu8jb7rf.apps.googleusercontent.com',
  );

  /// Whether a Supabase project has been configured for this build.
  static bool get cloudConfigured =>
      supabaseUrl.startsWith('https://') && supabaseAnonKey.isNotEmpty;

  static void validate() {
    if (!cloudConfigured && !demoModeEnabled) {
      throw StateError(
        'WarrantyVault is misconfigured: SUPABASE_URL / SUPABASE_ANON_KEY were '
        'not provided and ENABLE_DEMO_MODE is false. Pass them via '
        '`--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...` '
        '(see docs/15-environment-and-setup.md).',
      );
    }
  }
}
