import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/di/providers.dart';
import 'core/storage/app_database.dart';
import 'core/storage/graphic_cache_store.dart';
import 'core/storage/legacy_cache_migrator.dart';
import 'core/storage/token_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final db = AppDatabase();
  final graphicStore = GraphicCacheStore.create();
  final tokenStore = TokenStore();

  await LegacyCacheMigrator(
    prefs: prefs,
    db: db,
    graphicStore: graphicStore,
  ).migrateIfNeeded();

  final initialConfig = await loadInitialBackendConfig(prefs, tokenStore);

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appDatabaseProvider.overrideWithValue(db),
        graphicCacheStoreProvider.overrideWithValue(graphicStore),
        tokenStoreProvider.overrideWithValue(tokenStore),
        initialBackendConfigProvider.overrideWithValue(initialConfig),
      ],
      child: const KandlyApp(),
    ),
  );
}
