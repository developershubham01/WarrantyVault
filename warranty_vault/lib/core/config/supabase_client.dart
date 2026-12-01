import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_config.dart';

/// Lazily-created Supabase client using ONLY public configuration
/// (URL + anon key). Service-role keys never appear here (docs/06, docs/09).
class SupabaseBootstrap {
  SupabaseBootstrap._();

  static SupabaseClient? _client;

  static SupabaseClient? get clientOrNull {
    if (!AppConfig.cloudConfigured) return null;
    return _client ??= SupabaseClient(
      AppConfig.supabaseUrl,
      AppConfig.supabaseAnonKey,
    );
  }
}
