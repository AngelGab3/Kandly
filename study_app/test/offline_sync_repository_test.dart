import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_app/core/storage/app_database.dart';
import 'package:study_app/core/storage/graphic_cache_store.dart';
import 'package:study_app/core/storage/token_store.dart';
import 'package:study_app/features/session/data/local_mirror_repository.dart';
import 'package:study_app/features/session/data/offline_first_repository.dart';
import 'package:study_app/features/session/data/supabase_cloud_repository.dart';
import 'package:study_app/features/session/domain/study_models.dart';

class _MockHttpClient extends Mock implements http.Client {}

void main() {
  setUpAll(() {
    registerFallbackValue(Uri.parse('http://127.0.0.1:8765'));
  });

  test('OfflineFirstBackendRepository caches in Drift, queues offline mutations, and flushes on reconnect', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final graphicStore = MemoryGraphicCacheStore();
    final mockHttp = _MockHttpClient();
    addTearDown(db.close);

    const svgSample = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 10 10"><path d="M0 0h10"/></svg>';

    // Seed initial card + SVG into offline repo while online
    when(() => mockHttp.get(Uri.parse('http://127.0.0.1:8765/cards/due')))
        .thenAnswer((_) async => http.Response(
              jsonEncode({
                'cards': [
                  {
                    'id': 'card-off-1',
                    'title': 'Gauge Invariance',
                    'archetype': 'oral_synthesis',
                    'language': 'en',
                    'subject_area': 'physics',
                    'notebook_title': 'Electrodynamics',
                    'prompt_latex': 'Define gauge transformation.',
                    'formal_synthesis_latex': r'$A_\mu \to A_\mu + \partial_\mu \lambda$',
                    'atomic_rubric': {'propositions': []},
                    'glossary_terms': ['gauge'],
                    'back_svg_url': '/graphics/card-off-1/back.svg',
                    'status': 'active',
                    'due': '2026-12-12T00:00:00Z',
                  },
                ],
              }),
              200,
            ));
    when(() => mockHttp.get(Uri.parse('http://127.0.0.1:8765/cards')))
        .thenAnswer((_) async => http.Response(jsonEncode({'cards': []}), 500));
    when(() => mockHttp.get(Uri.parse('http://127.0.0.1:8765/graphics/card-off-1/back.svg')))
        .thenAnswer((_) async => http.Response(svgSample, 200));

    final repo = OfflineFirstBackendRepository(
      db: db,
      graphicStore: graphicStore,
      prefs: prefs,
      tokenStore: TokenStore(),
      localClient: LocalMirrorClient(client: mockHttp),
      supabaseClient: SupabaseCloudClient(client: mockHttp),
      initialConfig: const BackendConfig(
        mode: BackendMode.localMac,
        localBaseUrl: 'http://127.0.0.1:8765',
      ),
    );

    final onlineDue = await repo.fetchDueCards();
    expect(onlineDue.isOffline, isFalse);
    expect(onlineDue.cards.length, 1);

    final fetchedSvg = await repo.fetchGraphicBytes('/graphics/card-off-1/back.svg');
    expect(utf8.decode(fetchedSvg ?? Uint8List(0)), contains('<svg'));

    // Simulate network outage
    when(() => mockHttp.get(Uri.parse('http://127.0.0.1:8765/cards/due')))
        .thenThrow(Exception('Connection refused'));
    when(() => mockHttp.get(Uri.parse('http://127.0.0.1:8765/graphics/card-off-1/back.svg')))
        .thenThrow(Exception('Connection refused'));
    when(
      () => mockHttp.post(
        Uri.parse('http://127.0.0.1:8765/functions/v1/evaluate-answer'),
        headers: any(named: 'headers'),
        body: any(named: 'body'),
      ),
    ).thenThrow(Exception('Offline'));

    final offlineDue = await repo.fetchDueCards();
    expect(offlineDue.isOffline, isTrue);
    expect(offlineDue.cards.length, 1);

    final cachedSvg = await repo.fetchGraphicBytes('/graphics/card-off-1/back.svg');
    expect(cachedSvg, equals(fetchedSvg));

    final evalQueued = await repo.evaluateAnswer(
      cardId: 'card-off-1',
      confidenceLevel: 2,
      attemptCount: 1,
      studentText: 'Gauge redundancy leaves F invariant.',
    );
    expect(evalQueued.queuedOffline, isTrue);
    expect(await repo.pendingQueueCount(), 1);

    // Reconnect and flush sync queue
    when(
      () => mockHttp.post(
        Uri.parse('http://127.0.0.1:8765/functions/v1/evaluate-answer'),
        headers: any(named: 'headers'),
        body: any(named: 'body'),
      ),
    ).thenAnswer((_) async => http.Response(
          jsonEncode({
            'status': 'completed',
            'proposition_results': [],
            'detected_errors': [],
            'feedback': 'Synced OK',
            'suggested_rating': 3,
          }),
          200,
        ));

    final flushed = await repo.flushPendingQueue();
    expect(flushed, 1);
    expect(await repo.pendingQueueCount(), 0);
  });
}
