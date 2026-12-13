import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../features/session/domain/study_models.dart';
import 'app_database.dart';
import 'graphic_cache_store.dart';

class LegacyMigrationReport {
  const LegacyMigrationReport({
    required this.alreadyMigrated,
    required this.cardsMigrated,
    required this.graphicsMigrated,
  });

  final bool alreadyMigrated;
  final int cardsMigrated;
  final int graphicsMigrated;
}

/// One-time atomic migration from v1 SharedPreferences keys into Drift + GraphicCacheStore.
class LegacyCacheMigrator {
  LegacyCacheMigrator({
    required SharedPreferences prefs,
    required AppDatabase db,
    required GraphicCacheStore graphicStore,
  }) : _prefs = prefs,
       _db = db,
       _graphicStore = graphicStore;

  static const kMigratedFlagKey = 'kandly_cache_migrated_v2';
  static const kBackendConfigKeyV2 = 'kandly_backend_config_v2';

  static const kLegacyConfigKey = 'mynotes_backend_config_v1';
  static const kLegacyCardsKey = 'mynotes_cached_cards_v1';
  static const kLegacyGraphicPrefix = 'mynotes_graphic_b64_';

  final SharedPreferences _prefs;
  final AppDatabase _db;
  final GraphicCacheStore _graphicStore;

  Future<LegacyMigrationReport> migrateIfNeeded() async {
    if (_prefs.getBool(kMigratedFlagKey) == true) {
      return const LegacyMigrationReport(
        alreadyMigrated: true,
        cardsMigrated: 0,
        graphicsMigrated: 0,
      );
    }

    // 1. Copy connection settings to v2 key (preserving existing configuration)
    if ((_prefs.getString(kBackendConfigKeyV2) ?? '').isEmpty) {
      final legacyCfgRaw = _prefs.getString(kLegacyConfigKey);
      if (legacyCfgRaw != null && legacyCfgRaw.isNotEmpty) {
        await _prefs.setString(kBackendConfigKeyV2, legacyCfgRaw);
      }
    }

    // 2. Migrate cached cards JSON -> Drift table
    var migratedCardsCount = 0;
    final legacyCardsRaw = _prefs.getString(kLegacyCardsKey);
    if (legacyCardsRaw != null && legacyCardsRaw.isNotEmpty) {
      final decoded = jsonDecode(legacyCardsRaw);
      if (decoded is List) {
        final cards = decoded
            .whereType<Map<String, dynamic>>()
            .map(StudyCard.fromApiJson)
            .where((c) => c.id.isNotEmpty)
            .toList();
        if (cards.isNotEmpty) {
          await _db.replaceCachedCards(cards);
          migratedCardsCount = cards.length;
        }
      }
    }

    // 3. Migrate base64 graphics -> GraphicCacheStore
    final graphicKeys = _prefs
        .getKeys()
        .where((k) => k.startsWith(kLegacyGraphicPrefix))
        .toList();
    var migratedGraphicsCount = 0;
    for (final key in graphicKeys) {
      final b64 = _prefs.getString(key);
      if (b64 == null || b64.isEmpty) continue;
      final bytes = base64Decode(b64);
      final cacheKey = key.substring(kLegacyGraphicPrefix.length);
      await _graphicStore.write(cacheKey, bytes);
      migratedGraphicsCount++;
    }

    // 4. Mark migrated and purge legacy base64 keys only after all writes succeed
    await _prefs.setBool(kMigratedFlagKey, true);
    for (final key in graphicKeys) {
      await _prefs.remove(key);
    }
    await _prefs.remove(kLegacyCardsKey);

    return LegacyMigrationReport(
      alreadyMigrated: false,
      cardsMigrated: migratedCardsCount,
      graphicsMigrated: migratedGraphicsCount,
    );
  }
}
