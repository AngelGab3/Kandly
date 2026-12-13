import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_app/core/storage/app_database.dart';
import 'package:study_app/core/storage/graphic_cache_store.dart';
import 'package:study_app/core/storage/legacy_cache_migrator.dart';

void main() {
  test('migrates v1 SharedPreferences cards & base64 graphics into Drift and GraphicCacheStore', () async {
    final svgBytes = Uint8List.fromList(utf8.encode('<svg viewBox="0 0 10 10"></svg>'));
    final b64Svg = base64Encode(svgBytes);

    SharedPreferences.setMockInitialValues({
      LegacyCacheMigrator.kLegacyConfigKey: jsonEncode({
        'mode': 'localMac',
        'localBaseUrl': 'http://127.0.0.1:8765',
      }),
      LegacyCacheMigrator.kLegacyCardsKey: jsonEncode([
        {
          'id': 'card-legacy-1',
          'title': 'Noether Theorem',
          'archetype': 'oral_synthesis',
          'language': 'en',
          'subject_area': 'physics',
          'notebook_title': 'Lagrangian Mechanics',
          'prompt_latex': r'State Noether theorem.',
          'formal_synthesis_latex': r'Every differentiable symmetry gives a conservation law.',
          'atomic_rubric': {'propositions': [], 'common_misconception': ''},
          'glossary_terms': ['symmetry'],
          'status': 'active',
        },
      ]),
      '${LegacyCacheMigrator.kLegacyGraphicPrefix}card_legacy_1_svg': b64Svg,
    });

    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final graphicStore = MemoryGraphicCacheStore();
    addTearDown(db.close);

    final report = await LegacyCacheMigrator(
      prefs: prefs,
      db: db,
      graphicStore: graphicStore,
    ).migrateIfNeeded();

    expect(report.alreadyMigrated, isFalse);
    expect(report.cardsMigrated, 1);
    expect(report.graphicsMigrated, 1);
    expect(prefs.getBool(LegacyCacheMigrator.kMigratedFlagKey), isTrue);
    expect(prefs.getString(LegacyCacheMigrator.kBackendConfigKeyV2), isNotNull);
    expect(prefs.getString(LegacyCacheMigrator.kLegacyCardsKey), isNull);
    expect(
      prefs.getString('${LegacyCacheMigrator.kLegacyGraphicPrefix}card_legacy_1_svg'),
      isNull,
    );

    final migratedCards = await db.loadAllCards();
    expect(migratedCards.length, 1);
    expect(migratedCards.first.title, 'Noether Theorem');

    final restoredBytes = await graphicStore.read('card_legacy_1_svg');
    expect(restoredBytes, equals(svgBytes));

    // Second run is a no-op
    final report2 = await LegacyCacheMigrator(
      prefs: prefs,
      db: db,
      graphicStore: graphicStore,
    ).migrateIfNeeded();
    expect(report2.alreadyMigrated, isTrue);
  });
}
