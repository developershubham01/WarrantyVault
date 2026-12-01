import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_config.dart';
import '../../config/supabase_client.dart';
import '../daos/documents_dao.dart';
import '../daos/products_dao.dart';
import '../daos/reminders_dao.dart';
import '../daos/sync_dao.dart';
import '../database_provider.dart';
import 'sync_engine.dart';

/// Per-user sync engine. Guest users sync locally only.
final syncEngineProvider = Provider.autoDispose.family<SyncEngine, String>((
  ref,
  userId,
) {
  final isGuest = userId.startsWith('local-');
  final client = (!isGuest && AppConfig.cloudConfigured)
      ? SupabaseBootstrap.clientOrNull
      : null;
  return SyncEngine(
    db: ref.watch(appDatabaseProvider),
    productsDao: ref.watch(productsDaoProvider),
    documentsDao: ref.watch(documentsDaoProvider),
    remindersDao: ref.watch(remindersDaoProvider),
    syncDao: ref.watch(syncDaoProvider),
    client: client,
  );
});
