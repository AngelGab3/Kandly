import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/notebooks/data/notebook_repository.dart';
import '../../features/session/data/local_mirror_repository.dart';
import '../../features/session/data/offline_first_repository.dart';
import '../../features/session/data/supabase_cloud_repository.dart';
import '../../features/session/domain/backend_repository.dart';
import '../../features/session/domain/study_models.dart';
import '../platform/local_notification_service.dart';
import '../platform/voice_recorder.dart';
import '../storage/app_database.dart';
import '../storage/graphic_cache_store.dart';
import '../storage/legacy_cache_migrator.dart';
import '../storage/token_store.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
SharedPreferences sharedPreferences(Ref ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden at startup');
}

@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
}

@Riverpod(keepAlive: true)
GraphicCacheStore graphicCacheStore(Ref ref) {
  return GraphicCacheStore.create();
}

@Riverpod(keepAlive: true)
TokenStore tokenStore(Ref ref) {
  return TokenStore();
}

@Riverpod(keepAlive: true)
LocalNotificationService localNotificationService(Ref ref) {
  return LocalNotificationService();
}

@Riverpod(keepAlive: true)
VoiceRecorder voiceRecorder(Ref ref) {
  final rec = VoiceRecorder.create();
  ref.onDispose(rec.dispose);
  return rec;
}

@Riverpod(keepAlive: true)
BackendConfig initialBackendConfig(Ref ref) {
  return const BackendConfig();
}

@Riverpod(keepAlive: true)
class BackendConfigState extends _$BackendConfigState {
  @override
  BackendConfig build() => ref.read(initialBackendConfigProvider);

  void set(BackendConfig next) => state = next;
}

@Riverpod(keepAlive: true)
BackendRepository backendRepository(Ref ref) {
  final httpClient = http.Client();
  ref.onDispose(httpClient.close);

  final prefs = ref.watch(sharedPreferencesProvider);
  final db = ref.watch(appDatabaseProvider);
  final graphicStore = ref.watch(graphicCacheStoreProvider);
  final tokenStore = ref.watch(tokenStoreProvider);
  final initialCfg = ref.read(initialBackendConfigProvider);

  return OfflineFirstBackendRepository(
    db: db,
    graphicStore: graphicStore,
    prefs: prefs,
    tokenStore: tokenStore,
    localClient: LocalMirrorClient(client: httpClient),
    supabaseClient: SupabaseCloudClient(client: httpClient),
    initialConfig: initialCfg,
    onConfigChanged: (cfg) {
      ref.read(backendConfigStateProvider.notifier).set(cfg);
    },
  );
}

@Riverpod(keepAlive: true)
NotebookRepository notebookRepository(Ref ref) {
  final httpClient = http.Client();
  ref.onDispose(httpClient.close);

  final db = ref.watch(appDatabaseProvider);
  final cacheStore = ref.watch(graphicCacheStoreProvider);
  final tokenStore = ref.watch(tokenStoreProvider);
  return NotebookRepository(
    db: db,
    client: httpClient,
    readConfig: () => ref.read(backendConfigStateProvider),
    cacheStore: cacheStore,
    tokenStore: tokenStore,
  );
}

@Riverpod(keepAlive: true)
class ThemeModeNotifier extends _$ThemeModeNotifier {
  static const _kThemeKey = 'kandly_theme_mode';

  @override
  ThemeMode build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final saved = prefs.getString(_kThemeKey) ?? 'light';
    return switch (saved) {
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.light,
    };
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    final prefs = ref.read(sharedPreferencesProvider);
    final str = switch (mode) {
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
      ThemeMode.light => 'light',
    };
    await prefs.setString(_kThemeKey, str);
  }
}

@riverpod
Future<HomeMetrics> homeMetrics(Ref ref) {
  return ref.watch(backendRepositoryProvider).fetchHomeMetrics();
}

@riverpod
Future<FetchCardsResult> libraryCards(Ref ref) {
  return ref.watch(backendRepositoryProvider).fetchAllCards();
}

@riverpod
Future<FetchCardsResult> dueCardsPreview(Ref ref) {
  return ref.watch(backendRepositoryProvider).fetchDueCards();
}

Future<BackendConfig> loadInitialBackendConfig(
  SharedPreferences prefs,
  TokenStore tokenStore,
) async {
  final raw = prefs.getString(LegacyCacheMigrator.kBackendConfigKeyV2) ??
      prefs.getString(LegacyCacheMigrator.kLegacyConfigKey);
  var cfg = BackendConfig(
    localBaseUrl: LocalMirrorClient.detectDefaultLocalUrl(),
  );
  if (raw != null && raw.isNotEmpty) {
    try {
      cfg = BackendConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      if (cfg.localBaseUrl.trim().isEmpty) {
        cfg = cfg.copyWith(
          localBaseUrl: LocalMirrorClient.detectDefaultLocalUrl(),
        );
      }
    } catch (_) {}
  }
  final tokens = await tokenStore.readTokens();
  final geminiKey = await tokenStore.readGeminiApiKey();
  final geminiModel = await tokenStore.readGeminiModel();
  if (tokens.accessToken.isNotEmpty ||
      tokens.refreshToken.isNotEmpty ||
      geminiKey.isNotEmpty) {
    cfg = cfg.copyWith(
      supabaseAccessToken: tokens.accessToken,
      supabaseRefreshToken: tokens.refreshToken,
      supabaseTokenExpiresAtMs: tokens.expiresAtMs,
      geminiApiKey: geminiKey,
      geminiModel: geminiModel,
    );
  }
  return cfg;
}
