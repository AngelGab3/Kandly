import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_app/core/platform/apple_vision_ocr.dart';
import 'package:study_app/core/storage/app_database.dart';
import 'package:study_app/core/storage/graphic_cache_store.dart';
import 'package:study_app/core/storage/token_store.dart';
import 'package:study_app/features/notebooks/data/notebook_repository.dart';
import 'package:study_app/features/notebooks/domain/local_flashcard_engine.dart';
import 'package:study_app/features/notebooks/domain/local_manuscript_engine.dart';
import 'package:study_app/features/notebooks/domain/notebook_models.dart';
import 'package:study_app/features/session/data/local_mirror_repository.dart';
import 'package:study_app/features/session/data/offline_first_repository.dart';
import 'package:study_app/features/session/data/supabase_cloud_repository.dart';
import 'package:study_app/features/session/domain/study_models.dart';

InkStroke _lineStroke(String id, Offset a, Offset b, {int steps = 6}) {
  return InkStroke(
    id: id,
    tool: InkToolKind.technicalPen,
    colorArgb: 0xFF1A1816,
    baseWidth: 2.0,
    points: [
      for (var i = 0; i <= steps; i++)
        InkPoint(
          x: a.dx + (b.dx - a.dx) * (i / steps),
          y: a.dy + (b.dy - a.dy) * (i / steps),
        ),
    ],
  );
}

void main() {
  group('Phase 1 Local Algorithmic Engines (Flutter)', () {
    test('LocalManuscriptEngine.orderBlocksByXYCut reads left column completely before right column', () {
      const blocks = [
        VisionOcrBlock(text: 'L1', x: 0.06, y: 0.08, width: 0.34, height: 0.03),
        VisionOcrBlock(text: 'R1', x: 0.56, y: 0.10, width: 0.34, height: 0.03),
        VisionOcrBlock(text: 'L2', x: 0.06, y: 0.18, width: 0.34, height: 0.03),
        VisionOcrBlock(text: 'R2', x: 0.56, y: 0.20, width: 0.34, height: 0.03),
      ];

      final ordered = LocalManuscriptEngine.orderBlocksByXYCut(blocks);
      expect(ordered.map((b) => b.text).toList(), ['L1', 'L2', 'R1', 'R2']);
    });

    test('LocalManuscriptEngine extracts arrow hierarchy, academic callouts, and expanded STEM LaTeX', () {
      // Arrow from block A (y ~ 120) -> block B (y ~ 230) -> block C (y ~ 340)
      final arrowAB = _lineStroke('arr1', const Offset(180, 148), const Offset(220, 224));
      final arrowBC = _lineStroke('arr2', const Offset(240, 260), const Offset(290, 334));

      final page = NotebookPage(
        id: 'p-alg',
        notebookId: 'nb-alg',
        pageIndex: 0,
        strokes: [arrowAB, arrowBC],
      );

      const ocr = VisionOcrResult(
        text: 'Teorema (Cauchy): Si f es holomorfa en Ω, entonces ∮ f(z) dz = 0.',
        lines: [],
        confidence: 0.94,
        blocks: [
          VisionOcrBlock(
            text: 'Grupo Unitario',
            x: 0.12,
            y: 0.11,
            width: 0.20,
            height: 0.025,
          ),
          VisionOcrBlock(
            text: 'Preserva norma',
            x: 0.20,
            y: 0.22,
            width: 0.20,
            height: 0.025,
          ),
          VisionOcrBlock(
            text: 'Eigenvalores en S^1',
            x: 0.28,
            y: 0.33,
            width: 0.22,
            height: 0.025,
          ),
          VisionOcrBlock(
            text: 'Teorema (Cauchy): Si f es holomorfa en Ω, entonces ∮ f(z) dz = 0.',
            x: 0.08,
            y: 0.50,
            width: 0.72,
            height: 0.026,
          ),
        ],
      );

      final analysis = LocalManuscriptEngine.analyzePageLocally(
        notebook: const StudioNotebook(
          id: 'nb-alg',
          title: 'Variable Compleja',
          subjectArea: 'mathematics',
        ),
        page: page,
        ocrResult: ocr,
      );

      expect(analysis.markdown, contains('- Grupo Unitario'));
      expect(analysis.markdown, contains('  - Preserva norma'));
      expect(analysis.markdown, contains('    - Eigenvalores en S^1'));
      expect(
        analysis.markdown,
        contains('> **Teorema (Cauchy):** Si f es holomorfa en Ω, entonces ∮ f(z) dz = 0.'),
      );

      expect(
        LocalManuscriptEngine.normalizeOcrText(
          '∂ψ/∂t = α·√(x+1) + |ψ>',
          forLatexBlock: true,
        ),
        r'\frac{\partial \psi}{\partial t} = \alpha \cdot \sqrt{x + 1} + \ket{\psi}',
      );
    });

    test('LocalFlashcardEngine generates multi-archetype cards with SVG occlusion and semantic_bridge', () {
      const sampleSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 420 260">
  <line x1="60" y1="200" x2="340" y2="200" stroke="#1E1B18" stroke-width="2" />
  <line x1="60" y1="200" x2="60" y2="40" stroke="#1E1B18" stroke-width="2" />
  <text x="180" y="95" fill="#1E1B18" font-size="13">y = mx + b</text>
  <text x="260" y="185" fill="#1E1B18" font-size="13">pendiente m</text>
</svg>''';

      final corpus = '''
# Electrodinámica Clásica

## Ley de Gauss
> **Teorema (Gauss):** Si S es una superficie cerrada que encierra una carga total Q, entonces el flujo eléctrico neto es Q sobre permitividad.

\$\$
\\nabla \\cdot E = \\frac{\\rho}{\\varepsilon_0}
\$\$

## Esquema de flujo radial
$sampleSvg

> **Definición:** El campo eléctrico representa la fuerza electrostática por unidad de carga de prueba positiva.
''';

      const nb = StudioNotebook(
        id: 'nb-electro',
        title: 'Electrodinámica Clásica',
        subjectArea: 'physics',
        language: 'es',
        pages: [NotebookPage(id: 'pg-1', notebookId: 'nb-electro', pageIndex: 0)],
      );

      const otherNbCard = StudyCard(
        id: 'other-1',
        title: 'Teorema de Divergencia',
        archetype: 'hypothesis_breaker',
        language: 'es',
        subjectArea: 'mathematics',
        notebookId: 'nb-calc-vec',
        notebookTitle: 'Cálculo Vectorial',
        promptLatex: 'Relaciona el flujo en superficie cerrada con la divergencia del campo.',
        formalSynthesisLatex: 'Flujo neto en superficie cerrada equivale a la integral de divergencia.',
      );

      var seq = 0;
      final cards = LocalFlashcardEngine.generateFromNotebook(
        notebook: nb,
        corpus: corpus,
        existingCards: const [otherNbCard],
        maxCards: 5,
        idGenerator: () => 'loc-${++seq}',
        nowIso: '2026-12-14T00:00:00Z',
      );

      expect(cards.length, greaterThanOrEqualTo(4));
      final archetypes = cards.map((c) => c.archetype).toSet();
      expect(archetypes, contains('hypothesis_breaker'));
      expect(archetypes, contains('visual_prediction'));
      expect(archetypes, contains('oral_synthesis'));
      expect(archetypes, contains('semantic_bridge'));

      final vis = cards.firstWhere((c) => c.archetype == 'visual_prediction');
      expect(vis.frontSvgUrl, startsWith('data:image/svg+xml;base64,'));
      expect(vis.backSvgUrl, startsWith('data:image/svg+xml;base64,'));
      final frontSvgDecoded = utf8.decode(
        base64Decode(vis.frontSvgUrl!.split(',').last),
      );
      expect(frontSvgDecoded, contains('[1?]'));
      expect(frontSvgDecoded, isNot(contains('y = mx + b')));

      for (final c in cards) {
        expect(c.atomicRubric.propositions.length, greaterThanOrEqualTo(2));
        expect(c.glossaryTerms, isNotEmpty);
        final sumWeights = c.atomicRubric.propositions.fold<double>(
          0.0,
          (acc, p) => acc + p.weight,
        );
        expect(sumWeights, closeTo(1.0, 0.05));
      }
    });

    test('NotebookRepository.generateFlashcardsNow & OfflineFirstBackendRepository.fetchGraphicBytes work 100% offline', () async {
      SharedPreferences.setMockInitialValues({'kandly_local_only_no_ai_v1': true});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      var httpCalls = 0;
      final mockClient = MockClient((_) async {
        httpCalls++;
        throw StateError('Network must not be called in offline mode');
      });

      final repo = NotebookRepository(
        db: db,
        client: mockClient,
        readConfig: () => const BackendConfig(mode: BackendMode.localMac),
        tokenStore: TokenStore(),
      );

      const nb = StudioNotebook(
        id: 'nb-off',
        title: 'Mecánica Analítica',
        subjectArea: 'physics',
        language: 'es',
        structuredDocMarkdown: r'''
# Mecánica Analítica

> **Teorema (Noether):** Si la acción es invariante bajo un grupo continuo de simetrías, entonces existe una cantidad conservada asociada.

$$
\frac{d}{dt}\frac{\partial L}{\partial \dot{q}} - \frac{\partial L}{\partial q} = 0
$$

> **Definición:** El lagrangiano L se define como la diferencia entre energía cinética T y energía potencial V.
''',
        pages: [NotebookPage(id: 'pg-off-1', notebookId: 'nb-off', pageIndex: 0)],
      );
      await db.upsertLocalNotebook(nb);

      final firstRun = await repo.generateFlashcardsNow(
        notebookIds: const ['nb-off'],
        maxCardsPerNotebook: 4,
      );
      expect(httpCalls, 0);
      expect(firstRun.createdCards, greaterThanOrEqualTo(3));

      // Second run deduplicates existing cards cleanly
      final secondRun = await repo.generateFlashcardsNow(
        notebookIds: const ['nb-off'],
        maxCardsPerNotebook: 4,
      );
      expect(secondRun.createdCards, 0);

      // Verify data:image/svg+xml;base64 decoding in OfflineFirstBackendRepository
      final studyRepo = OfflineFirstBackendRepository(
        db: db,
        graphicStore: MemoryGraphicCacheStore(),
        prefs: prefs,
        tokenStore: TokenStore(),
        localClient: LocalMirrorClient(client: mockClient),
        supabaseClient: SupabaseCloudClient(client: mockClient),
        initialConfig: const BackendConfig(mode: BackendMode.localMac),
      );
      const rawSvg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 10 10"></svg>';
      final uri = 'data:image/svg+xml;base64,${base64Encode(utf8.encode(rawSvg))}';
      final bytes = await studyRepo.fetchGraphicBytes(uri);
      expect(httpCalls, 0);
      expect(bytes, isNotNull);
      expect(utf8.decode(bytes!), rawSvg);
    });
  });
}
