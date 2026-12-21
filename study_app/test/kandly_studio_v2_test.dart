import 'dart:convert';
import 'dart:io' show ZLibEncoder;
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_app/core/ai/direct_gemini_client.dart';
import 'package:study_app/core/di/providers.dart';
import 'package:study_app/core/storage/app_database.dart';
import 'package:study_app/core/storage/graphic_cache_store.dart';
import 'package:study_app/core/storage/legacy_cache_migrator.dart';
import 'package:study_app/core/storage/token_store.dart';
import 'package:study_app/core/theme/app_theme.dart';
import 'package:study_app/core/theme/appearance_prefs.dart';
import 'package:study_app/core/theme/kandly_theme.dart';
import 'package:study_app/features/library/presentation/library_screen.dart';
import 'package:study_app/features/notebooks/data/local_cnote_parser.dart';
import 'package:study_app/features/notebooks/data/notebook_exporter.dart';
import 'package:study_app/features/notebooks/data/notebook_repository.dart';
import 'package:study_app/features/notebooks/domain/geometry_engine.dart';
import 'package:study_app/features/notebooks/domain/notebook_models.dart';
import 'package:study_app/features/notebooks/presentation/notebook_editor_screen.dart';
import 'package:study_app/features/notebooks/presentation/notebooks_home_screen.dart';
import 'package:study_app/features/notebooks/presentation/page_canvas_view.dart';
import 'package:study_app/features/notebooks/presentation/page_thumbnails_sheet.dart';
import 'package:study_app/features/pomodoro/pomodoro_controller.dart';
import 'package:study_app/features/session/data/local_mirror_repository.dart';
import 'package:study_app/features/session/data/offline_first_repository.dart';
import 'package:study_app/features/session/data/supabase_cloud_repository.dart';
import 'package:study_app/features/session/domain/study_models.dart';
import 'package:study_app/features/session/presentation/math_markdown_text.dart';
import 'package:study_app/features/settings/presentation/settings_screen.dart';
import 'package:study_app/features/tutorial/tutorial_screen.dart';
import 'package:study_app/features/tutorial/welcome_notebook_seeder.dart';

/// Builds a real ZIP archive (supporting both stored method 0 and raw-deflate method 8)
/// to test our pure-Dart on-device `.cnote` parser thoroughly.
Uint8List _buildTestZip(Map<String, Uint8List> files, {bool deflate = true}) {
  final localBuf = BytesBuilder();
  final centralBuf = BytesBuilder();
  final encoder = ZLibEncoder(raw: true);

  for (final entry in files.entries) {
    final nameBytes = utf8.encode(entry.key);
    final raw = entry.value;
    final comp = deflate ? Uint8List.fromList(encoder.convert(raw)) : raw;
    final method = deflate ? 8 : 0;
    final localOffset = localBuf.length;

    final lh = ByteData(30);
    lh.setUint32(0, 0x04034b50, Endian.little);
    lh.setUint16(4, 20, Endian.little);
    lh.setUint16(8, method, Endian.little);
    lh.setUint32(18, comp.length, Endian.little);
    lh.setUint32(22, raw.length, Endian.little);
    lh.setUint16(26, nameBytes.length, Endian.little);
    localBuf.add(lh.buffer.asUint8List());
    localBuf.add(nameBytes);
    localBuf.add(comp);

    final cd = ByteData(46);
    cd.setUint32(0, 0x02014b50, Endian.little);
    cd.setUint16(4, 20, Endian.little);
    cd.setUint16(6, 20, Endian.little);
    cd.setUint16(10, method, Endian.little);
    cd.setUint32(20, comp.length, Endian.little);
    cd.setUint32(24, raw.length, Endian.little);
    cd.setUint16(28, nameBytes.length, Endian.little);
    cd.setUint32(42, localOffset, Endian.little);
    centralBuf.add(cd.buffer.asUint8List());
    centralBuf.add(nameBytes);
  }

  final cdOffset = localBuf.length;
  final cdBytes = centralBuf.toBytes();
  final out = BytesBuilder()
    ..add(localBuf.toBytes())
    ..add(cdBytes);

  final eocd = ByteData(22);
  eocd.setUint32(0, 0x06054b50, Endian.little);
  eocd.setUint16(8, files.length, Endian.little);
  eocd.setUint16(10, files.length, Endian.little);
  eocd.setUint32(12, cdBytes.length, Endian.little);
  eocd.setUint32(16, cdOffset, Endian.little);
  out.add(eocd.buffer.asUint8List());
  return out.toBytes();
}

Uint8List _encodeVarint(int v) {
  final out = <int>[];
  var x = v;
  while (x >= 0x80) {
    out.add((x & 0x7F) | 0x80);
    x >>= 7;
  }
  out.add(x & 0x7F);
  return Uint8List.fromList(out);
}

Uint8List _protoBytesField(int fieldNum, Uint8List data) {
  final b = BytesBuilder()
    ..add(_encodeVarint((fieldNum << 3) | 2))
    ..add(_encodeVarint(data.length))
    ..add(data);
  return b.toBytes();
}

Uint8List _protoFloatField(int fieldNum, double v) {
  final d = ByteData(4)..setFloat32(0, v, Endian.little);
  final b = BytesBuilder()
    ..add(_encodeVarint((fieldNum << 3) | 5))
    ..add(d.buffer.asUint8List());
  return b.toBytes();
}

/// Encodes a valid CollaNote `_dkDrawing` protobuf blob with 1 stroke of 2 points.
String _buildSampleDkDrawingBase64() {
  final pt1 = (BytesBuilder()
        ..add(_protoFloatField(1, 100.0))
        ..add(_protoFloatField(2, 200.0))
        ..add(_protoFloatField(3, 4.0)))
      .toBytes();
  final pt2 = (BytesBuilder()
        ..add(_protoFloatField(1, 300.0))
        ..add(_protoFloatField(2, 250.0))
        ..add(_protoFloatField(3, 4.0)))
      .toBytes();
  final color = (BytesBuilder()
        ..add(_protoFloatField(1, 0.9))
        ..add(_protoFloatField(2, 0.36))
        ..add(_protoFloatField(3, 0.0))
        ..add(_protoFloatField(4, 1.0)))
      .toBytes();
  final brush = (BytesBuilder()
        ..add(_protoFloatField(1, 4.0))
        ..add(_protoBytesField(2, color)))
      .toBytes();
  final stroke = (BytesBuilder()
        ..add(_protoBytesField(1, Uint8List.fromList(utf8.encode('st_cnote_1'))))
        ..add(_protoBytesField(2, pt1))
        ..add(_protoBytesField(2, pt2))
        ..add(_protoBytesField(3, brush)))
      .toBytes();
  final top = _protoBytesField(1, stroke);
  return base64Encode(top);
}

void main() {
  group('Kandly Studio v2 On-Device Importer & Exporter (Zero Server)', () {
    test('Imports deflated .cnote archive 100% offline even when 127.0.0.1:8765 refuses connections', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final repo = NotebookRepository(
        db: db,
        client: MockClient((_) async => throw http.ClientException('Connection refused')),
        readConfig: () => const BackendConfig(localBaseUrl: 'http://127.0.0.1:8765'),
      );

      final cnoteBytes = _buildTestZip({
        'Algebra_Lineal.cnote': Uint8List.fromList(
          utf8.encode(jsonEncode({'size': [1050, 1485]})),
        ),
        '0.cpage': Uint8List.fromList(
          utf8.encode(jsonEncode({'_dkDrawing': [_buildSampleDkDrawingBase64()]})),
        ),
      }, deflate: true);

      final imported = await repo.importCnote(
        bytes: cnoteBytes,
        filename: 'Algebra_Lineal.cnote',
      );
      expect(imported.title, 'Algebra Lineal');
      expect(imported.subjectArea, isEmpty);
      expect(imported.pages.length, 1);
      expect(imported.pages.first.strokes.length, 1);
      expect(imported.pages.first.strokes.first.points.length, 2);
      expect(imported.pages.first.strokes.first.points.first.x, greaterThan(50.0));
    });

    test('Imports PDF 100% offline and exports valid PDF, Markdown, LaTeX, and round-trip .knote.json', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final cache = MemoryGraphicCacheStore();

      final repo = NotebookRepository(
        db: db,
        client: MockClient((_) async => throw http.ClientException('Connection refused')),
        readConfig: () => const BackendConfig(),
        cacheStore: cache,
      );

      final sampleNb = WelcomeNotebookSeeder.buildWelcomeNotebook();
      final pdfBytes = NotebookExporter.toVectorPdfBytes(sampleNb);
      expect(utf8.decode(pdfBytes.sublist(0, 8)), startsWith('%PDF-1.4'));
      expect(LocalCnoteParser.estimatePdfPageCount(pdfBytes), 1);

      final importedPdf = await repo.importPdf(
        bytes: pdfBytes,
        filename: 'Guia_Stokes.pdf',
      );
      expect(importedPdf.title, 'Guia Stokes');
      expect(importedPdf.sourceType, 'pdf_reading');
      expect(importedPdf.pages.length, 1);
      expect(importedPdf.pages.first.pdfAssetPath, startsWith('local_pdf://'));

      // Markdown & LaTeX export
      final md = NotebookExporter.toMarkdown(sampleNb);
      final tex = NotebookExporter.toLatex(sampleNb);
      expect(md, contains('Teorema de Stokes'));
      expect(tex, contains(r'\documentclass[11pt,letterpaper]{article}'));

      // Round-trip .knote.json export -> import
      final bundleBytes = NotebookExporter.toKnoteJsonBytes(sampleNb);
      final reimported = await repo.importCnote(
        bytes: bundleBytes,
        filename: 'Bienvenida.knote.json',
      );
      expect(reimported.pages.first.strokes.length, sampleNb.pages.first.strokes.length);
      expect(reimported.pages.first.objects.length, sampleNb.pages.first.objects.length);
    });
  });

  group('Freehand Lasso Contour Preservation & Tuned Auto-Shapes', () {
    test('Freehand Lasso preserves exact irregular contour instead of collapsing to rectangle', () {
      const irregularPoly = [
        Offset(100, 100),
        Offset(180, 90),
        Offset(240, 140),
        Offset(200, 210),
        Offset(120, 190),
      ];
      const stroke = InkStroke(
        id: 's1',
        tool: InkToolKind.fountainPen,
        colorArgb: 0xFF1A1816,
        baseWidth: 2.5,
        points: [InkPoint(x: 150, y: 140), InkPoint(x: 180, y: 150)],
      );
      final res = computeLassoSelection(
        strokes: const [stroke],
        objects: const [],
        polygon: irregularPoly,
      );
      expect(res.strokeIds, equals({'s1'}));
      expect(res.lassoPolygon.length, 5);
      expect(res.lassoPolygon[2], const Offset(240, 140));
    });

    test('Tuned Auto-Shape ignores tiny handwritten letters so normal writing never snaps', () {
      var seq = 0;
      // Tiny 'o'-like letter (~18pt diameter) should NOT snap
      const tinyStroke = InkStroke(
        id: 'tiny_o',
        tool: InkToolKind.fountainPen,
        colorArgb: 0xFF1A1816,
        baseWidth: 2.4,
        points: [
          InkPoint(x: 100, y: 100),
          InkPoint(x: 112, y: 102),
          InkPoint(x: 114, y: 112),
          InkPoint(x: 102, y: 114),
          InkPoint(x: 100, y: 102),
        ],
      );
      expect(recognizeHoldToSnapShape(tinyStroke, nextId: () => 's_${seq++}'), isNull);
    });
  });

  group('Folders, Batch Delete, Instant Flashcards, Direct Gemini BYOK & Pomodoro', () {
    test('Folders includeInFlashcards filter, instant generation, and batch deletion work offline in Drift', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final repo = NotebookRepository(
        db: db,
        client: MockClient((_) async => throw http.ClientException('Offline')),
        readConfig: () => const BackendConfig(),
      );

      final fInclude = await repo.createFolder(
        name: 'Análisis Matemático II',
        subjectArea: 'mathematics',
        includeInFlashcards: true,
      );
      final fExclude = await repo.createFolder(
        name: 'Borradores',
        includeInFlashcards: false,
      );

      final nb1 = await repo.createNotebook(
        title: 'Variedades',
        subjectArea: 'mathematics',
        folderId: fInclude.id,
        folderName: fInclude.name,
      );
      await repo.updateNotebookMetadata(
        nb1.copyWith(
          structuredDocMarkdown:
              '# Variedades\n\n> **Definición:** Una variedad diferenciable es un espacio localmente euclidiano con atlas suave.',
        ),
      );
      final nb2 = await repo.createNotebook(
        title: 'Lista compras',
        subjectArea: 'interdisciplinary',
        folderId: fExclude.id,
        folderName: fExclude.name,
      );

      final genRes = await repo.generateFlashcardsNow();
      expect(genRes.processedNotebooks, 1);
      expect(genRes.createdCards, 1);

      final cards = await db.loadAllCards();
      expect(cards.length, 1);
      expect(cards.first.notebookId, nb1.id);

      await db.deleteCachedCards([cards.first.id]);
      expect(await db.loadAllCards(), isEmpty);

      await repo.batchDeleteNotebooks([nb1.id, nb2.id]);
      expect(await db.loadLocalNotebooks(), isEmpty);
    });

    test('Calibrated flashcard budget, archetype clamping, support note split, and empty skip', () async {
      // 1. Empty and boilerplate notes -> 0 cards
      final emptyBudget = computeEffectiveCardBudget(
        '---\ntitle: Prueba\n---\n\n## Página 1\n\n> [!info] Cuaderno Kandly Studio',
        5,
      );
      expect(emptyBudget.isEmptySource, isTrue);
      expect(emptyBudget.effectiveMaxCards, 0);

      // 2. Short Prueba 2 note -> capped at 2, no visual, conditional allowed
      const prueba2 =
          r'# Repaso Algebra lineal'
          '\n\n'
          r'Una matriz orthogonal $M \in \mathbb{R}^{2\times 2}$ cumple que si '
          r'$M = [e_1 \mid e_2]$, entonces $\langle e_i, e_j \rangle = \delta_{ij}$ '
          r'y ademas $\|M\vec{v}\| = \|\vec{v}\|$';
      final b2 = computeEffectiveCardBudget(prueba2, 5);
      expect(b2.isEmptySource, isFalse);
      expect(b2.effectiveMaxCards, 2);
      expect(b2.hasVisual, isFalse);
      expect(b2.hasConditional, isTrue);

      // 3. Support note formatting & splitting (no raw **)
      final merged = formatSynthesisWithSupportNote(
        r'Cumple $\langle e_i, e_j \rangle = \delta_{ij}$.',
        '> **Nota de apoyo:** Columnas ortonormales.',
        'es',
      );
      expect(merged.contains('**'), isFalse);
      final parts = splitSynthesisAndSupportNote(merged);
      expect(parts.core, r'Cumple $\langle e_i, e_j \rangle = \delta_{ij}$.');
      expect(parts.supportNote, 'Columnas ortonormales.');
      expect(parts.isEnglish, isFalse);

      final plainParts = splitSynthesisAndSupportNote(r'Solo $\|M\vec{v}\| = \|\vec{v}\|$.');
      expect(plainParts.supportNote, isNull);

      // 4. DirectGeminiClient clamps disallowed archetypes and normalizes rubric
      String? capturedPrompt;
      final mockClient = MockClient((req) async {
        capturedPrompt = req.body;
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'text': jsonEncode({
                        'cards': [
                          {
                            'title': 'Columnas de M',
                            'archetype': 'semantic_bridge',
                            'prompt_latex': r'¿Qué cumple $\langle e_i, e_j \rangle$?',
                            'formal_synthesis_latex': r'$\langle e_i, e_j \rangle = \delta_{ij}$.',
                            'support_note': 'Son ortonormales.',
                            'atomic_rubric': {
                              'propositions': [
                                {'id': 'p1', 'statement': 'Delta de Kronecker', 'required': false, 'weight': 2},
                                {'id': 'p2', 'statement': 'Columnas e_i y e_j', 'required': false, 'weight': 2},
                              ],
                            },
                          },
                        ],
                      }),
                    },
                  ],
                },
              },
            ],
          }),
          200,
        );
      });
      final direct = DirectGeminiClient(client: mockClient);
      final sampleNb = StudioNotebook(
        id: 'nb-p2',
        title: 'Prueba 2',
        subjectArea: 'mathematics',
        language: 'es',
        updatedAt: '2026-12-20T00:00:00Z',
        pages: const [],
      );
      final cards = await direct.generateFlashcardsFromContent(
        apiKey: 'AIzaTEST',
        notebook: sampleNb,
        corpus: prueba2,
        allowedArchetypes: const ['oral_synthesis', 'hypothesis_breaker'],
        maxCards: 2,
      );
      expect(capturedPrompt, contains('Maximum allowed cards: 2'));
      expect(cards.length, 1);
      expect(cards.first.archetype, 'oral_synthesis');
      expect(cards.first.formalSynthesisLatex, contains('Nota de apoyo: Son ortonormales.'));
      expect(cards.first.atomicRubric.propositions.any((p) => p.required), isTrue);
      final weightSum = cards.first.atomicRubric.propositions.fold<double>(
        0,
        (a, p) => a + p.weight,
      );
      expect(weightSum, closeTo(1.0, 0.02));

      // 5. Empty notebook skipped cleanly in NotebookRepository.generateFlashcardsNow
      SharedPreferences.setMockInitialValues({});
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = NotebookRepository(
        db: db,
        client: mockClient,
        readConfig: () => const BackendConfig(),
      );
      final emptyNb = await repo.createNotebook(
        title: 'Vacía',
        subjectArea: 'mathematics',
      );
      final emptyRes = await repo.generateFlashcardsNow(notebookIds: [emptyNb.id]);
      expect(emptyRes.processedNotebooks, 0);
      expect(emptyRes.createdCards, 0);
      expect(await db.loadAllCards(), isEmpty);
    });

    test('Direct Gemini BYOK executes OCR, Structured Doc, and Flashcards without leaking key to SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final mockGeminiHttp = MockClient((req) async {
        expect(req.url.host, 'generativelanguage.googleapis.com');
        final body = req.body;
        if (body.contains('editorial STEM typesetter')) {
          return http.Response(
            jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {
                        'text': jsonEncode({
                          'markdown': r'# Documento Limpio\n\n$$\nabla \times B = \mu_0 J$$',
                        }),
                      },
                    ],
                  },
                },
              ],
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'text': jsonEncode({
                        'latex': r'\nabla \cdot E = \rho/\varepsilon_0',
                        'display_latex': r'$$\nabla \cdot E = \rho/\varepsilon_0$$',
                        'confidence': 0.96,
                      }),
                    },
                  ],
                },
              },
            ],
          }),
          200,
        );
      });

      final directClient = DirectGeminiClient(client: mockGeminiHttp);
      final tokenStore = TokenStore();
      final backendRepo = OfflineFirstBackendRepository(
        db: db,
        graphicStore: MemoryGraphicCacheStore(),
        prefs: prefs,
        tokenStore: tokenStore,
        localClient: LocalMirrorClient(client: mockGeminiHttp),
        supabaseClient: SupabaseCloudClient(client: mockGeminiHttp),
        directGeminiClient: directClient,
        initialConfig: const BackendConfig(),
      );

      await backendRepo.updateConfig(
        const BackendConfig(
          mode: BackendMode.directGemini,
          geminiApiKey: 'AIzaSyTEST_SECRET_KEY_123',
        ),
      );

      // Verify key is NEVER saved in plaintext BackendConfig JSON in SharedPreferences
      final savedCfgRaw = prefs.getString(LegacyCacheMigrator.kBackendConfigKeyV2) ?? '';
      expect(savedCfgRaw.contains('AIzaSyTEST_SECRET_KEY_123'), isFalse);

      final ocr = await backendRepo.recognizePencil(
        pngBytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]),
      );
      expect(ocr.latex, contains(r'\nabla \cdot E'));

      final nbRepo = NotebookRepository(
        db: db,
        client: mockGeminiHttp,
        readConfig: () => backendRepo.config,
        directGeminiClient: directClient,
      );
      final nb = await nbRepo.createNotebook(title: 'Maxwell', subjectArea: 'physics');
      final docRes = await nbRepo.generateStructuredDocument(notebook: nb);
      expect(docRes.source, 'direct_gemini');
      expect(docRes.markdown, contains('Documento Limpio'));
    });

    test('PomodoroNotifier presets, transitions, and 6 Editorial Themes + Graphics sync work cleanly', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      // Pomodoro presets & phase transitions
      final pomo = container.read(pomodoroProvider.notifier);
      expect(container.read(pomodoroProvider).remainingSeconds, 25 * 60);
      pomo.selectPreset(PomodoroPreset.deep50);
      expect(container.read(pomodoroProvider).remainingSeconds, 50 * 60);
      pomo.skipPhase();
      expect(container.read(pomodoroProvider).phase, PomodoroPhase.breakTime);
      expect(container.read(pomodoroProvider).remainingSeconds, 10 * 60);

      // 6 Themes & graphics palette sync
      for (final id in KandlyThemeId.values) {
        final themeData = AppTheme.forThemeId(id);
        expect(themeData.extension<KandlyTheme>(), isNotNull);
      }
      await container
          .read(kandlyThemeIdProvider.notifier)
          .setTheme(KandlyThemeId.nordicNight);
      expect(
        container.read(effectiveGraphicsThemeIdProvider),
        KandlyThemeId.nordicNight,
      );
      await container
          .read(syncGraphicsWithUiThemeProvider.notifier)
          .setSynced(false);
      await container
          .read(graphicsThemeIdProvider.notifier)
          .setTheme(KandlyThemeId.academicSepia);
      expect(
        container.read(effectiveGraphicsThemeIdProvider),
        KandlyThemeId.academicSepia,
      );
    });
  });

  group('Kandly Studio v2 Redesigned UI Widgets', () {
    testWidgets('NotebookEditorScreen toggles Manuscrito <-> Documento Editorial and shows left rail without bottom toolbar', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final nb = await WelcomeNotebookSeeder.ensureWelcomeNotebook(db);
      final repo = NotebookRepository(
        db: db,
        client: MockClient((_) async => throw http.ClientException('Offline')),
        readConfig: () => const BackendConfig(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
            notebookRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            theme: AppTheme.forThemeId(KandlyThemeId.studyBlue),
            home: NotebookEditorScreen(notebookId: nb.id),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cuaderno de Bienvenida'), findsOneWidget);
      expect(find.text('Manuscrito'), findsOneWidget);
      expect(find.text('Documento'), findsOneWidget);
      expect(find.byTooltip('Pomodoro de enfoque'), findsOneWidget);

      // Switch to Structured Editorial Document view
      await tester.tap(find.text('Documento'));
      await tester.pumpAndSettle();
      expect(find.text('Convertir esta página'), findsOneWidget);
      expect(find.text('Todo el cuaderno'), findsOneWidget);
    });

    testWidgets('NotebooksHomeScreen renders CollaNote-style folders, quick pill, and NewNotebookModal', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final repo = NotebookRepository(
        db: db,
        client: MockClient((_) async => throw http.ClientException('Offline')),
        readConfig: () => const BackendConfig(),
      );
      await repo.createFolder(name: 'Análisis Matemático II');
      await repo.createNotebook(title: 'Quantum Computing', subjectArea: 'physics');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
            notebookRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const NotebooksHomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Análisis Matemático II'), findsOneWidget);
      expect(find.text('Editar'), findsOneWidget);
      expect(find.text('Nota rápida'), findsOneWidget);
      expect(find.text('Nueva carpeta'), findsOneWidget);
      expect(find.text('Flashcards'), findsOneWidget);

      // Tap '+' quick button to open NewNotebookModal with Papel | Plantillas | Portada
      await tester.tap(find.byTooltip('Nuevo cuaderno'));
      await tester.pumpAndSettle();
      expect(find.text('Papel'), findsOneWidget);
      expect(find.text('Plantillas'), findsOneWidget);
      expect(find.text('Portada'), findsOneWidget);
    });

    testWidgets('TutorialScreen renders onboarding guide and welcome notebook CTA', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: MaterialApp(
            theme: AppTheme.forThemeId(KandlyThemeId.sageForest),
            home: const TutorialScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Tutorial y Guía'), findsOneWidget);
      expect(find.text('Abrir Cuaderno de Bienvenida'), findsOneWidget);
    });

    testWidgets('SettingsScreen renders all 6 editorial themes and graphics sync controls', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: MaterialApp(
            theme: AppTheme.forThemeId(KandlyThemeId.academicSepia),
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Durazno Crema'), findsAtLeastNWidgets(1));
      expect(find.text('Cacao Nocturno'), findsAtLeastNWidgets(1));
      expect(find.text('Cielo Algodón'), findsAtLeastNWidgets(1));
      expect(find.text('Noche Índigo'), findsAtLeastNWidgets(1));
      expect(find.text('Matcha Latte'), findsAtLeastNWidgets(1));
      expect(find.text('Lavanda Miel'), findsAtLeastNWidgets(1));
    });

    testWidgets('LibraryScreen renders Editar multi-select delete and Generar ahora actions', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const LibraryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Editar'), findsOneWidget);
      expect(find.text('Generar ahora'), findsOneWidget);
    });
  });

  group('Kandly Studio v2 Deep Regression Tests', () {
    test('DirectGeminiClient.parseLlmJsonObject repairs unescaped LaTeX backslashes without control-char corruption', () {
      const rawWithInvalidEscapes =
          '```json\n{"latex": "\\nabla \\cdot E = \\frac{\\rho}{\\varepsilon_0} + \\alpha \\int_0^1 \\begin{pmatrix}1\\end{pmatrix}", "display_latex": "\$\$\\frac{1}{2}\$\$", "confidence": 0.94}\n```';
      final parsed = DirectGeminiClient.parseLlmJsonObject(rawWithInvalidEscapes);
      expect(parsed['latex'], contains(r'\nabla'));
      expect(parsed['latex'], contains(r'\frac{\rho}{\varepsilon_0}'));
      expect(parsed['latex'], contains(r'\alpha'));
      expect(parsed['latex'], contains(r'\begin{pmatrix}'));
      expect(parsed['latex'].toString().contains('\u000c'), isFalse);
      expect(parsed['latex'].toString().contains('\u0008'), isFalse);

      // Even when JSON is syntactically valid (only \frac -> \f), must not produce form-feed!
      const rawValidButCorrupt = '{"latex": "\\frac{a}{b}", "markdown": "Line 1\\n\\nLine 2"}';
      final parsed2 = DirectGeminiClient.parseLlmJsonObject(rawValidButCorrupt);
      expect(parsed2['latex'], r'\frac{a}{b}');
      expect(parsed2['markdown'], 'Line 1\n\nLine 2');
    });

    test('LocalCnoteParser preserves uniform circle aspect ratio, meta name, embedded PDF, and large dynamic-Huffman deflate', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final cache = MemoryGraphicCacheStore();
      final repo = NotebookRepository(
        db: db,
        client: MockClient((_) async => throw http.ClientException('Offline')),
        readConfig: () => const BackendConfig(),
        cacheStore: cache,
      );

      // Build a real 1-page PDF to embed inside CollaNote `importedPdfDatas`
      final samplePdf = NotebookExporter.toVectorPdfBytes(
        WelcomeNotebookSeeder.buildWelcomeNotebook(),
      );

      // Build a large multi-stroke square (200x200 in 1050x1485 space) to force dynamic Huffman compression
      final manyDraws = List<String>.filled(45, _buildSampleDkDrawingBase64());
      final ptA = (BytesBuilder()
            ..add(_protoFloatField(1, 100.0))
            ..add(_protoFloatField(2, 100.0))
            ..add(_protoFloatField(3, 3.0)))
          .toBytes();
      final ptB = (BytesBuilder()
            ..add(_protoFloatField(1, 300.0))
            ..add(_protoFloatField(2, 300.0))
            ..add(_protoFloatField(3, 3.0)))
          .toBytes();
      final diagStroke = (BytesBuilder()
            ..add(_protoBytesField(1, Uint8List.fromList(utf8.encode('st_diag'))))
            ..add(_protoBytesField(2, ptA))
            ..add(_protoBytesField(2, ptB)))
          .toBytes();
      final diagB64 = base64Encode(_protoBytesField(1, diagStroke));

      final cnoteBytes = _buildTestZip({
        'note.cnote': Uint8List.fromList(
          utf8.encode(
            jsonEncode({
              'name': 'Análisis Complejo',
              'size': [1050, 1485],
              'importedPdfDatas': [base64Encode(samplePdf)],
            }),
          ),
        ),
        '0.cpage': Uint8List.fromList(
          utf8.encode(jsonEncode({'_dkDrawing': [diagB64, ...manyDraws]})),
        ),
      }, deflate: true);

      final imported = await repo.importCnote(
        bytes: cnoteBytes,
        filename: 'raw_export.cnote',
      );
      expect(imported.title, 'Análisis Complejo');
      expect(imported.pages.first.pdfAssetPath, startsWith('local_pdf://'));
      expect(imported.pages.first.strokes.length, 46);

      // Verify uniform aspect ratio: dx (200) and dy (200) MUST scale identically!
      final firstStroke = imported.pages.first.strokes.first;
      final dx = (firstStroke.points[1].x - firstStroke.points[0].x).abs();
      final dy = (firstStroke.points[1].y - firstStroke.points[0].y).abs();
      expect((dx - dy).abs(), lessThan(0.01));

      // Verify embedded PDF bytes were stored in offline cache
      final cacheKey = imported.pages.first.pdfAssetPath!.substring('local_pdf://'.length);
      final cachedPdf = await cache.read(cacheKey);
      expect(cachedPdf, isNotNull);
      expect(cachedPdf!.length, samplePdf.length);
    });

    test('NotebookExporter preserves Spanish accents in WinAnsi PDF, builds Editorial PDF, and sanitizes SVG/Markdown in .tex', () {
      final nb = StudioNotebook(
        id: 'nb_esp',
        title: 'Análisis Matemático II',
        subjectArea: 'mathematics',
        structuredDocMarkdown: r'''# Análisis Matemático II

> **Definición:** Sea $f: \mathbb{R}^n \to \mathbb{R}$ diferenciable al 100%.

<svg viewBox="0 0 100 100"><circle cx="50" cy="50" r="40"/></svg>

- **Teorema:** $\nabla f(x_0) = 0$ implica punto crítico.

$$\int_0^1 x^2\,dx = \frac{1}{3}$$
''',
        pages: const [
          NotebookPage(id: 'p1', notebookId: 'nb_esp', pageIndex: 0),
        ],
      );

      final edPdf = NotebookExporter.toEditorialPdfBytes(nb);
      final edPdfLatin1 = latin1.decode(edPdf);
      expect(edPdfLatin1, startsWith('%PDF-1.4'));
      expect(edPdfLatin1, contains('/WinAnsiEncoding'));
      expect(edPdfLatin1, contains('Análisis Matemático II'));
      expect(edPdfLatin1, contains('Definición'));

      final tex = NotebookExporter.toLatex(nb);
      expect(tex, isNot(contains('<svg')));
      expect(tex, contains(r'\textbf{Definición:}'));
      expect(tex, contains(r'100\%'));
      expect(tex, contains(r'\begin{itemize}'));
      expect(tex, contains(r'\frac{1}{3}'));
    });

    testWidgets('NotebookEditorScreen "Convertir esta página" from Documento view sends non-empty PNG to OCR', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final nb = await WelcomeNotebookSeeder.ensureWelcomeNotebook(db);
      var sawPngInlineData = false;

      final mockClient = MockClient((req) async {
        if (req.url.host == 'generativelanguage.googleapis.com') {
          final parsedBody = jsonDecode(req.body) as Map<String, dynamic>;
          final contents = parsedBody['contents'] as List<dynamic>;
          final parts = (contents.first as Map<String, dynamic>)['parts'] as List<dynamic>;
          for (final part in parts.whereType<Map<String, dynamic>>()) {
            final inline = part['inline_data'] as Map<String, dynamic>?;
            if (inline != null &&
                inline['mime_type'] == 'image/png' &&
                (inline['data']?.toString().length ?? 0) > 100) {
              sawPngInlineData = true;
            }
          }
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'candidates': [
                  {
                    'content': {
                      'parts': [
                        {
                          'text': '{"markdown": "# Transcripción Real\\n\\n\$\$\\\\int_0^1 x\\\\,dx\$\$"}',
                        },
                      ],
                    },
                  },
                ],
              }),
            ),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        throw http.ClientException('Offline');
      });

      final repo = NotebookRepository(
        db: db,
        client: mockClient,
        readConfig: () => const BackendConfig(
          mode: BackendMode.directGemini,
          geminiApiKey: 'AIzaTestKey123',
        ),
        directGeminiClient: DirectGeminiClient(client: mockClient),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
            notebookRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: NotebookEditorScreen(notebookId: nb.id),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Documento view FIRST (unmounting PageCanvasView!) then tap Convertir esta página
      await tester.tap(find.text('Documento'));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.text('Convertir esta página'));
        // Allow Skia ui.Picture.toImage(), MockClient HTTP response, and Drift SQLite persist to finish
        for (var i = 0; i < 40; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 25));
          final reloaded = await db.loadLocalNotebookDocument(nb.id);
          if (reloaded != null &&
              reloaded.pages.first.structuredDocMarkdown.contains('Transcripción Real')) {
            break;
          }
        }
      });
      await tester.pumpAndSettle();

      expect(sawPngInlineData, isTrue);
      expect(find.text('Transcripción Real'), findsOneWidget);
    });

    testWidgets('PageCanvasView palm touch does NOT cancel Apple Pencil stroke, and Socratic delete + FSRS pin remain clickable', (tester) async {
      tester.view.physicalSize = const Size(1000, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      InkStroke? committedStroke;
      CanvasObject? deletedObj;
      PageAnchorMarker? tappedAnchor;

      const socraticObj = CanvasObject(
        id: 'soc_1',
        pageId: 'pg_1',
        objectType: CanvasObjectType.socraticNote,
        x: 420,
        y: 60,
        width: 220,
        height: 120,
        data: {'marginal_note': 'Verifica continuidad', 'socratic_question': '¿Es compacta?'},
      );
      const anchor = PageAnchorMarker(
        cardId: 'c1',
        conceptId: 'con1',
        notebookId: 'nb_1',
        pageId: 'pg_1',
        pageIndex: 0,
        title: 'Teorema de Stokes',
        archetype: 'oral_synthesis',
        anchorBbox: AnchorBBox(x: 100, y: 200, width: 200, height: 80),
      );
      const page = NotebookPage(
        id: 'pg_1',
        notebookId: 'nb_1',
        pageIndex: 0,
        objects: [socraticObj],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: PageCanvasView(
                page: page,
                toolMode: CanvasToolMode.fountainPen,
                inkColor: const Color(0xFF1A1816),
                strokeWidth: 2.5,
                stylusOnly: true,
                highlighterStraightLine: false,
                eraserHighlighterOnly: false,
                ruler: const RulerOverlayState(),
                anchors: const [anchor],
                isRecordingAudio: false,
                recordingElapsedMs: 0,
                audioPlaybackMs: null,
                isAudioPlaying: false,
                pdfBackgroundBytes: null,
                highlightBbox: null,
                selectedStrokeIds: const {},
                selectedObjectIds: const {},
                selectionBbox: null,
                onStrokeCommitted: (s) => committedStroke = s,
                onAutoShapeCommitted: (_) {},
                onVectorErase: (_) {},
                onPartialErase: (_) {},
                onLassoSelected: (_) {},
                onLassoDragged: (_) {},
                onTapCreateObject: (_, _) {},
                onUpdateObject: (_) {},
                onEditObject: (_) {},
                onDeleteObject: (o) => deletedObj = o,
                onEyedropColor: (_) {},
                onAudioTapSeek: (_) {},
                onAnchorTapped: (a) => tappedAnchor = a,
                onRulerChanged: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Resting palm touch down + simultaneous Apple Pencil stroke -> stroke MUST commit!
      final palm = await tester.startGesture(
        const Offset(300, 400),
        kind: PointerDeviceKind.touch,
      );
      final pencil = await tester.startGesture(
        const Offset(80, 120),
        kind: PointerDeviceKind.stylus,
      );
      await pencil.moveTo(const Offset(180, 140));
      await pencil.moveTo(const Offset(240, 160));
      await pencil.up();
      await palm.up();
      await tester.pump();
      expect(committedStroke, isNotNull);
      expect(committedStroke!.points.length, greaterThanOrEqualTo(2));

      // 2. Tapping Socratic note X delete icon fires onDeleteObject (not hijacked by arena recognizer!)
      await tester.tap(find.byIcon(CupertinoIcons.xmark_circle_fill));
      await tester.pump();
      expect(deletedObj?.id, 'soc_1');

      // 3. Tapping FSRS margin pin fires onAnchorTapped
      await tester.tap(find.byIcon(CupertinoIcons.bolt_fill));
      await tester.pump();
      expect(tappedAnchor?.cardId, 'c1');
    });

    testWidgets('PageThumbnailsSheet supports Editar multi-select batch page deletion', (tester) async {
      Set<String>? deletedPageIds;
      const nb = StudioNotebook(
        id: 'nb_pages',
        title: 'Multi-Página',
        subjectArea: 'mathematics',
        pageCount: 3,
        pages: [
          NotebookPage(id: 'p1', notebookId: 'nb_pages', pageIndex: 0),
          NotebookPage(id: 'p2', notebookId: 'nb_pages', pageIndex: 1),
          NotebookPage(id: 'p3', notebookId: 'nb_pages', pageIndex: 2),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showPageThumbnailsSheet(
                  ctx,
                  notebook: nb,
                  activePageIndex: 0,
                  onJumpToPage: (_) {},
                  onInsertBlankPage: (_) {},
                  onInsertPdfPages: (_) {},
                  onDuplicatePage: (_) {},
                  onDeletePage: (_) {},
                  onDeletePages: (ids) => deletedPageIds = ids,
                  onMovePage: (_, _) {},
                  onChangeTemplate: (_, _) {},
                  onToggleOrientation: (_) {},
                  onToggleBookmark: (_) {},
                ),
                child: const Text('Abrir Páginas'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir Páginas'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pág. 2'));
      await tester.tap(find.text('Pág. 3'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eliminar (2)'));
      await tester.pumpAndSettle();

      expect(deletedPageIds, equals({'p2', 'p3'}));
    });

    testWidgets('Compact mobile width (390x844) renders NotebooksHomeScreen and NewNotebookModal tabs without overflow', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final repo = NotebookRepository(
        db: db,
        client: MockClient((_) async => throw http.ClientException('Offline')),
        readConfig: () => const BackendConfig(),
      );
      await repo.createFolder(name: 'Física Cuántica');
      await repo.createNotebook(title: 'Operadores', subjectArea: 'physics');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
            notebookRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const NotebooksHomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open NewNotebookModal and visit all 3 tabs (Papel, Plantillas, Portada) at 390px width
      await tester.tap(find.byTooltip('Nuevo cuaderno'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plantillas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Portada'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    test('Drift folder rename propagates to notebooks & Cognitive Lasso falls back from failing Mac LAN to Direct Gemini BYOK', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final fallbackClient = MockClient((req) async {
        if (req.url.host == '127.0.0.1' && req.url.path == '/health') {
          return http.Response('{"ok": true}', 200);
        }
        if (req.url.host == '127.0.0.1' && req.url.path == '/lasso/audit-proof') {
          return http.Response('Internal Server Error', 500);
        }
        if (req.url.host == 'generativelanguage.googleapis.com') {
          return http.Response(
            jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {
                        'text': '{"verdict":"needs_hypothesis","marginal_note":"Falta compacidad","socratic_question":"¿Dónde usas que K es compacto?","missing_hypotheses":["compacidad"]}',
                      },
                    ],
                  },
                },
              ],
            }),
            200,
          );
        }
        return http.Response('{}', 200);
      });

      final repo = NotebookRepository(
        db: db,
        client: fallbackClient,
        readConfig: () => const BackendConfig(
          localBaseUrl: 'http://127.0.0.1:8765',
          geminiApiKey: 'AIzaFallbackKey',
        ),
        directGeminiClient: DirectGeminiClient(client: fallbackClient),
      );

      final folder = await repo.createFolder(name: 'Cálculo I');
      final nb = await repo.createNotebook(
        title: 'Límites',
        subjectArea: 'mathematics',
        folderId: folder.id,
        folderName: folder.name,
      );
      await repo.updateFolder(folder.copyWith(name: 'Cálculo Diferencial'));
      final reloadedNb = await db.loadLocalNotebookDocument(nb.id);
      expect(reloadedNb?.folderName, 'Cálculo Diferencial');

      // Audit proof: Mac LAN returns 500 -> must transparently fall back to Direct Gemini BYOK
      final audit = await repo.auditProofSelection(
        notebookId: nb.id,
        pageId: nb.pages.first.id,
        bbox: const AnchorBBox(x: 10, y: 10, width: 100, height: 100),
        pngBytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]),
      );
      expect(audit.verdict, 'needs_hypothesis');
      expect(audit.marginalNote, contains('compacidad'));
    });
  });
}
