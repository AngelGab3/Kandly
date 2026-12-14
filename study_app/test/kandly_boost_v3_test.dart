import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:study_app/core/ai/direct_gemini_client.dart';
import 'package:study_app/core/auth/google_auth_service.dart';
import 'package:study_app/core/di/providers.dart';
import 'package:study_app/core/platform/apple_vision_ocr.dart';
import 'package:study_app/core/storage/app_database.dart';
import 'package:study_app/core/storage/token_store.dart';
import 'package:study_app/core/sync/smart_sync_engine.dart';
import 'package:study_app/core/theme/app_theme.dart';
import 'package:study_app/core/theme/appearance_prefs.dart';
import 'package:study_app/core/theme/kandly_theme.dart';
import 'package:study_app/features/home/presentation/home_screen.dart';
import 'package:study_app/features/notebooks/data/local_cnote_parser.dart';
import 'package:study_app/features/notebooks/data/notebook_exporter.dart';
import 'package:study_app/features/notebooks/data/notebook_repository.dart';
import 'package:study_app/features/notebooks/domain/notebook_models.dart';
import 'package:study_app/features/notebooks/presentation/notebook_editor_screen.dart';
import 'package:study_app/features/notebooks/presentation/notebooks_home_screen.dart';
import 'package:study_app/features/notebooks/presentation/structured_document_view.dart';
import 'package:study_app/features/pomodoro/pomodoro_controller.dart';
import 'package:study_app/features/session/domain/backend_repository.dart';
import 'package:study_app/features/session/domain/study_models.dart';
import 'package:study_app/features/settings/presentation/settings_screen.dart';

/// Builds a genuine ZIP64 archive using 0xFFFFFFFF size sentinels + 0x0001 ZIP64 Extra Field
/// (matching iPadOS CollaNote exports that caused FormatException previously).
Uint8List _buildSyntheticZip64Archive(Map<String, Uint8List> files) {
  final out = BytesBuilder();
  final centralEntries = <Uint8List>[];

  void writeU16(BytesBuilder b, int v) {
    b.addByte(v & 0xFF);
    b.addByte((v >> 8) & 0xFF);
  }

  void writeU32(BytesBuilder b, int v) {
    b.addByte(v & 0xFF);
    b.addByte((v >> 8) & 0xFF);
    b.addByte((v >> 16) & 0xFF);
    b.addByte((v >> 24) & 0xFF);
  }

  void writeU64(BytesBuilder b, int v) {
    writeU32(b, v & 0xFFFFFFFF);
    writeU32(b, (v >> 32) & 0xFFFFFFFF);
  }

  for (final entry in files.entries) {
    final nameBytes = utf8.encode(entry.key);
    final payload = entry.value;
    final localOffset = out.length;

    // ZIP64 extra field (header 0x0001, size 16: uncompressed + compressed)
    final localExtra = BytesBuilder();
    writeU16(localExtra, 0x0001);
    writeU16(localExtra, 16);
    writeU64(localExtra, payload.length);
    writeU64(localExtra, payload.length);
    final localExtraBytes = localExtra.toBytes();

    // Local File Header with 0xFFFFFFFF sentinels + data descriptor flag (0x0008)
    writeU32(out, 0x04034b50);
    writeU16(out, 45); // version 4.5 (ZIP64)
    writeU16(out, 0x0008); // data descriptor flag
    writeU16(out, 0); // stored
    writeU16(out, 0);
    writeU16(out, 0);
    writeU32(out, 0); // crc
    writeU32(out, 0xFFFFFFFF); // compSize sentinel
    writeU32(out, 0xFFFFFFFF); // uncompSize sentinel
    writeU16(out, nameBytes.length);
    writeU16(out, localExtraBytes.length);
    out.add(nameBytes);
    out.add(localExtraBytes);
    out.add(payload);

    // Central Directory Entry with 0xFFFFFFFF sentinels + ZIP64 extra field
    final cdExtra = BytesBuilder();
    writeU16(cdExtra, 0x0001);
    writeU16(cdExtra, 24);
    writeU64(cdExtra, payload.length);
    writeU64(cdExtra, payload.length);
    writeU64(cdExtra, localOffset);
    final cdExtraBytes = cdExtra.toBytes();

    final cd = BytesBuilder();
    writeU32(cd, 0x02014b50);
    writeU16(cd, 45);
    writeU16(cd, 45);
    writeU16(cd, 0x0008);
    writeU16(cd, 0);
    writeU16(cd, 0);
    writeU16(cd, 0);
    writeU32(cd, 0);
    writeU32(cd, 0xFFFFFFFF);
    writeU32(cd, 0xFFFFFFFF);
    writeU16(cd, nameBytes.length);
    writeU16(cd, cdExtraBytes.length);
    writeU16(cd, 0);
    writeU16(cd, 0);
    writeU16(cd, 0);
    writeU32(cd, 0);
    writeU32(cd, 0xFFFFFFFF); // localHeaderOffset sentinel
    cd.add(nameBytes);
    cd.add(cdExtraBytes);
    centralEntries.add(cd.toBytes());
  }

  final cdStartOffset = out.length;
  for (final cd in centralEntries) {
    out.add(cd);
  }
  final cdSize = out.length - cdStartOffset;

  // ZIP64 End of Central Directory Record (0x06064b50)
  final zip64EocdOffset = out.length;
  writeU32(out, 0x06064b50);
  writeU64(out, 44);
  writeU16(out, 45);
  writeU16(out, 45);
  writeU32(out, 0);
  writeU32(out, 0);
  writeU64(out, centralEntries.length);
  writeU64(out, centralEntries.length);
  writeU64(out, cdSize);
  writeU64(out, cdStartOffset);

  // ZIP64 EOCD Locator (0x07064b50)
  writeU32(out, 0x07064b50);
  writeU32(out, 0);
  writeU64(out, zip64EocdOffset);
  writeU32(out, 1);

  // Standard EOCD (0x06054b50) with 0xFFFF / 0xFFFFFFFF sentinels
  writeU32(out, 0x06054b50);
  writeU16(out, 0);
  writeU16(out, 0);
  writeU16(out, 0xFFFF);
  writeU16(out, 0xFFFF);
  writeU32(out, 0xFFFFFFFF);
  writeU32(out, 0xFFFFFFFF);
  writeU16(out, 0);

  return out.toBytes();
}

void main() {
  group('Phase 1 — .cnote ZIP64 Importer & Paper Templates', () {
    test('parses synthetic ZIP64 .cnote archive with 0xFFFFFFFF sentinels and ruled paper template', () {
      final metadata = jsonEncode({
        'name': 'Cálculo Vectorial',
        'paperOrTemplate': 'Gray Notelined S',
        'bookmarks': [0],
      });
      final pageJson = jsonEncode({
        '_dkDrawing': const [],
      });

      final archiveBytes = _buildSyntheticZip64Archive({
        'Calculo.cnote': Uint8List.fromList(utf8.encode(metadata)),
        '0.cpage': Uint8List.fromList(utf8.encode(pageJson)),
      });

      final parsed = LocalCnoteParser.parseCnoteOrBundle(
        bytes: archiveBytes,
        filename: 'Calculo.cnote',
      );
      expect(parsed.title, 'Cálculo Vectorial');
      expect(parsed.defaultTemplate, PaperTemplate.ruled);
      expect(parsed.pages.length, 1);
      expect(parsed.pages.first.isBookmarked, isTrue);
    });

    test('parses real user CollaNote ZIP64 file from Downloads if present on disk', () {
      final sampleFile = File(
        '/Users/vero/Downloads/Nueva Nota 2024-01-09 14-09-28.cnote',
      );
      if (!sampleFile.existsSync()) return;

      final bytes = sampleFile.readAsBytesSync();
      final parsed = LocalCnoteParser.parseCnoteOrBundle(
        bytes: bytes,
        filename: 'Nueva Nota 2024-01-09 14-09-28.cnote',
      );
      expect(parsed.pages, isNotEmpty);
      expect(parsed.defaultTemplate, PaperTemplate.ruled);
      final totalStrokes = parsed.pages.fold<int>(
        0,
        (sum, p) => sum + p.strokes.length,
      );
      expect(totalStrokes, greaterThan(0));
    });
  });

  group('Phase 1 — Theme Light↔Dark Pairing & Memory', () {
    test('toggling dark and light preserves the user chosen light and dark themes across all 4 pairs', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(kandlyThemeIdProvider.notifier);

      // Start on Azul Estudio (light) -> toggle dark -> Noche Nórdica -> toggle light -> Azul Estudio!
      await notifier.setTheme(KandlyThemeId.studyBlue);
      expect(container.read(kandlyThemeIdProvider), KandlyThemeId.studyBlue);

      await notifier.toggleLightDark();
      expect(container.read(kandlyThemeIdProvider), KandlyThemeId.nordicNight);

      await notifier.toggleLightDark();
      expect(container.read(kandlyThemeIdProvider), KandlyThemeId.studyBlue);

      // Bosque Salvia <-> Bosque Nocturno
      await notifier.setTheme(KandlyThemeId.sageForest);
      await notifier.toggleLightDark();
      expect(container.read(kandlyThemeIdProvider), KandlyThemeId.sageNight);
      await notifier.toggleLightDark();
      expect(container.read(kandlyThemeIdProvider), KandlyThemeId.sageForest);

      // Sepia Académico <-> Sepia Nocturno
      await notifier.setTheme(KandlyThemeId.academicSepia);
      await notifier.toggleLightDark();
      expect(container.read(kandlyThemeIdProvider), KandlyThemeId.sepiaNight);
      await notifier.toggleLightDark();
      expect(container.read(kandlyThemeIdProvider), KandlyThemeId.academicSepia);

      // Papel Claro <-> Tinta Oscura
      await notifier.setTheme(KandlyThemeId.paperLight);
      await notifier.toggleLightDark();
      expect(container.read(kandlyThemeIdProvider), KandlyThemeId.inkDark);
      await notifier.toggleLightDark();
      expect(container.read(kandlyThemeIdProvider), KandlyThemeId.paperLight);

      // All 8 themes build valid ThemeData
      expect(KandlyThemeId.values.length, 8);
      for (final id in KandlyThemeId.values) {
        final theme = AppTheme.forThemeId(id);
        expect(theme.brightness, id.isDark ? Brightness.dark : Brightness.light);
      }
    });
  });

  group('Phase 1 — Editorial Document Modes, Markdown Callouts & Real PDF Rendering', () {
    test('DirectGeminiClient faithfulClean vs enrichedStudy sends mode-specific rules and NEVER leaks stale structuredDocMarkdown', () async {
      final capturedBodies = <String>[];
      final mockClient = MockClient((req) async {
        capturedBodies.add(req.body);
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'text': jsonEncode({
                        'markdown': '# Deep Learning\n- Tipos\n  - Supervisado',
                        'summary': 'Resumen fiel',
                        'concepts': ['Regresión Lineal Simple'],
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

      final gemini = DirectGeminiClient(client: mockClient);
      final fakePng = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);

      final nbWithStaleDoc = StudioNotebook(
        id: 'nb-dl',
        title: 'Deep Learning',
        subjectArea: 'computer_science',
        structuredDocMarkdown: 'STALE_TEXT_FROM_OLD_NOTE_DO_NOT_LEAK',
        pages: [
          NotebookPage(
            id: 'p1',
            notebookId: 'nb-dl',
            pageIndex: 0,
            structuredDocMarkdown: 'STALE_PAGE_DOC_DO_NOT_LEAK',
          ),
        ],
      );

      await gemini.generateStructuredDocument(
        apiKey: 'AIzaTestFakeKey',
        notebook: nbWithStaleDoc,
        pagePngs: [fakePng],
        mode: EditorialDocumentMode.faithfulClean,
      );

      await gemini.generateStructuredDocument(
        apiKey: 'AIzaTestFakeKey',
        notebook: nbWithStaleDoc,
        pagePngs: [fakePng],
        mode: EditorialDocumentMode.enrichedStudy,
      );

      expect(capturedBodies.length, 2);
      expect(capturedBodies[0], contains('FAITHFUL CLEAN'));
      expect(capturedBodies[0], contains('Fiel limpio'));
      expect(capturedBodies[0], isNot(contains('STALE_TEXT_FROM_OLD_NOTE_DO_NOT_LEAK')));
      expect(capturedBodies[0], isNot(contains('STALE_PAGE_DOC_DO_NOT_LEAK')));
      expect(capturedBodies[1], contains('ENRICHED STUDY'));
      expect(capturedBodies[1], contains('Nota de apoyo'));
      expect(capturedBodies[1], isNot(contains('STALE_TEXT_FROM_OLD_NOTE_DO_NOT_LEAK')));
    });

    test('NotebookExporter pure-Dart editorial PDF unifies bare `>` callouts, cleans math, and draws real SVG vector primitives without stub text', () {
      const markdown = '''
# Deep Learning: A Mathematical Physics Approach

- Tipos
  - Por refuerzo
  - No supervisado
  - Supervisado
    - Por ejemplo: Regresión Lineal Simple

\$\$\\hat{y} = mx + b\$\$

> **Nota de apoyo:**
>
> La regresión lineal simple ajusta una recta de mínimos cuadrados.

```svg
<svg viewBox="0 0 300 180" xmlns="http://www.w3.org/2000/svg">
  <line x1="30" y1="150" x2="270" y2="150" stroke="#1A1816" stroke-width="2" />
  <line x1="30" y1="150" x2="30" y2="20" stroke="#1A1816" stroke-width="2" />
  <circle cx="90" cy="110" r="4" fill="#E65C00" />
  <line x1="40" y1="140" x2="250" y2="40" stroke="#2563EB" stroke-width="2" />
</svg>
```
''';
      final nb = StudioNotebook(
        id: 'nb-dl',
        title: 'Deep Learning',
        subjectArea: 'computer_science',
        pages: [
          NotebookPage(
            id: 'p1',
            notebookId: 'nb-dl',
            pageIndex: 0,
            structuredDocMarkdown: markdown,
          ),
        ],
      );

      final pdfBytes = NotebookExporter.toEditorialPdfBytes(
        nb,
        overrideMarkdown: markdown,
      );
      final pdfText = latin1.decode(pdfBytes, allowInvalid: true);

      expect(pdfText.startsWith('%PDF-1.4'), isTrue);
      expect(pdfText, isNot(contains('[Diagrama vectorial SVG]')));
      expect(pdfText, isNot(contains('(svg) Tj')));
      expect(pdfText, isNot(contains(r'$$\hat{y}')));
      expect(pdfText, contains('y^ = mx + b'));
      // Real vector PDF stroke/move commands drawn from SVG primitives
      expect(pdfText, contains(' m '));
      expect(pdfText, contains(' l S'));
    });

    test('NotebookExporter.fromRgbPageSlicesToPdfBytes encodes multi-page RGB slices into RunLengthDecode PDF 1.4', () {
      final rgb = Uint8List(4 * 4 * 3);
      for (var i = 0; i < rgb.length; i += 3) {
        rgb[i] = 252;
        rgb[i + 1] = 249;
        rgb[i + 2] = 242;
      }

      final bytes = NotebookExporter.fromRgbPageSlicesToPdfBytes(
        title: 'Deep Learning',
        pages: [
          (rgbBytes: rgb, width: 4, height: 4),
          (rgbBytes: rgb, width: 4, height: 4),
        ],
      );
      final pdfText = latin1.decode(bytes, allowInvalid: true);

      expect(pdfText.startsWith('%PDF-1.4'), isTrue);
      expect(pdfText, contains('/Subtype /Image'));
      expect(pdfText, contains('/Filter /RunLengthDecode'));
      expect(pdfText, contains('/Count 2'));
      expect(pdfText, contains('%%EOF'));
    });

    testWidgets('StructuredDocumentView unifies multi-line `>` callout with bare `>` and renders nested bullet hierarchy cleanly', (tester) async {
      tester.view.physicalSize = const Size(1100, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const md = '''
# Deep Learning

- Tipos
  - Supervisado
    - Regresión Lineal Simple

> **Nota de apoyo:**
>
> Explicación separada del contenido original.
''';

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: StructuredDocumentView(
                notebook: const StudioNotebook(
                  id: 'nb-dl',
                  title: 'Deep Learning',
                  subjectArea: 'computer_science',
                ),
                markdown: md,
                busy: false,
                mode: EditorialDocumentMode.enrichedStudy,
                onModeChanged: (_) {},
                onConvertActivePage: () {},
                onConvertFullNotebook: () {},
                onSaveEditedMarkdown: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Deep Learning'), findsOneWidget);
      expect(find.text('Tipos'), findsOneWidget);
      expect(find.text('Supervisado'), findsOneWidget);
      expect(find.text('Regresión Lineal Simple'), findsOneWidget);
      expect(find.text('APOYO DE ESTUDIO'), findsOneWidget);
      expect(
        find.textContaining('Explicación separada del contenido original.'),
        findsOneWidget,
      );
      // Must NOT render stray `>` characters
      expect(find.text('>'), findsNothing);
    });
  });

  group('Phase 1 & 2 — Pomodoro, Independent Tool Popovers, Lasso & Atelier UI', () {
    test('PomodoroController supports 3 modes (Temporizador, Pomodoro, Cronómetro) and sound toggle', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(pomodoroProvider.notifier);
      ctrl.setMode(FocusTimerMode.timer);
      ctrl.setTimerDuration(hours: 0, minutes: 10, seconds: 30);
      expect(container.read(pomodoroProvider).mode, FocusTimerMode.timer);
      expect(container.read(pomodoroProvider).formattedRemaining, '10:30');

      ctrl.setMode(FocusTimerMode.stopwatch);
      expect(container.read(pomodoroProvider).mode, FocusTimerMode.stopwatch);
      expect(container.read(pomodoroProvider).formattedRemaining, '00:00');

      ctrl.toggleSound();
      expect(container.read(pomodoroProvider).soundEnabled, isFalse);
    });

    testWidgets('HomeScreen ("Hoy") no longer renders Pomodoro widget', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({'kandly_onboarding_done': true});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
            homeMetricsProvider.overrideWith(
              (ref) async => const HomeMetrics(
                dueCount: 3,
                streakDays: 5,
                activeTotal: 12,
              ),
            ),
            dueCardsPreviewProvider.overrideWith(
              (ref) async => const FetchCardsResult(cards: [], isOffline: false),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pomodoro de estudio'), findsNothing);
      expect(find.text('Temporizador'), findsNothing);
    });

    testWidgets('NotebookEditorScreen opens anchored popovers for Pen (Basics + Advanced), independent Eraser, Pomodoro, Document & Flashcards without auto-triggering', (tester) async {
      tester.view.physicalSize = const Size(1366, 920);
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
      final nb = await repo.createNotebook(
        title: 'Electromagnetismo',
        subjectArea: 'physics',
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

      // 1. Tap Pen (already active) -> opens CollaNote-style Pen popover with Básicos + Configuración Avanzada
      await tester.tap(find.byTooltip('Pluma estilográfica (presión)'));
      await tester.pumpAndSettle();
      expect(find.text('Básicos'), findsOneWidget);
      expect(find.text('Configuración Avanzada'), findsOneWidget);

      // Switch to Configuración Avanzada tab
      await tester.tap(find.text('Configuración Avanzada'));
      await tester.pumpAndSettle();
      expect(find.text('Mantener para dibujar una forma'), findsOneWidget);
      expect(find.text('Estabilizador'), findsOneWidget);
      expect(find.text('Mejores herramientas para todas las Notas'), findsOneWidget);
      expect(find.text('Reproducir sonido de escritura'), findsOneWidget);

      // Dismiss popover
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // 2. Tap independent Eraser twice (1st activates, 2nd opens Eraser popover)
      await tester.tap(find.byTooltip('Borrador'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Borrador'));
      await tester.pumpAndSettle();
      expect(find.text('Por trazo'), findsOneWidget);
      expect(find.text('Precisión parcial'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // 3. Tap left-rail Pomodoro button -> opens anchored Pomodoro popover with 3 tabs
      await tester.tap(find.byTooltip('Pomodoro de enfoque'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Temporizador'), findsOneWidget);
      expect(find.byTooltip('Pomodoro'), findsOneWidget);
      expect(find.byTooltip('Cronómetro'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // 4. Tap left-rail Documento Editorial button -> opens popover (does NOT auto-convert!)
      await tester.tap(find.byTooltip('Documento Editorial (opciones)'));
      await tester.pumpAndSettle();
      expect(find.text('Fiel limpio'), findsOneWidget);
      expect(find.text('Estudio enriquecido'), findsOneWidget);
      expect(find.text('Convertir esta página'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // 5. Tap left-rail Flashcards button -> opens popover (does NOT auto-generate!)
      await tester.tap(find.byTooltip('Flashcards (opciones)'));
      await tester.pumpAndSettle();
      expect(find.text('Generar Flashcards'), findsOneWidget);
      expect(find.text('Pág. 1'), findsWidgets);
      expect(find.text('Cuaderno (1)'), findsOneWidget);
    });

    testWidgets('NotebooksHomeScreen Flashcards header button opens anchored popover instead of auto-generating', (tester) async {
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
      await repo.createNotebook(title: 'Termodinámica', subjectArea: 'physics');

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

      await tester.tap(find.text('Flashcards'));
      await tester.pumpAndSettle();

      expect(find.text('Flashcards FSRS'), findsOneWidget);
      expect(find.text('Elegir cuadernos manualmente'), findsOneWidget);
    });
  });

  group('Phase 3 — Smart Sync Engine, Google OAuth PKCE & Apple Vision OCR', () {
    test('computePageContentHash is deterministic and sensitive to single stroke edits', () {
      final p1 = NotebookPage(
        id: 'pg-1',
        notebookId: 'nb-1',
        pageIndex: 0,
        strokes: [
          const InkStroke(
            id: 's1',
            tool: InkToolKind.fountainPen,
            colorArgb: 0xFF1A1816,
            baseWidth: 2.0,
            points: [InkPoint(x: 10, y: 20, pressure: 0.5)],
          ),
        ],
      );
      final h1 = computePageContentHash(p1);
      final h2 = computePageContentHash(p1);
      expect(h1, h2);
      expect(h1.length, 64); // SHA-256 hex

      final pEdited = p1.copyWith(
        strokes: [
          ...p1.strokes,
          const InkStroke(
            id: 's2',
            tool: InkToolKind.fountainPen,
            colorArgb: 0xFF1A1816,
            baseWidth: 2.0,
            points: [InkPoint(x: 30, y: 40, pressure: 0.6)],
          ),
        ],
      );
      expect(computePageContentHash(pEdited), isNot(h1));
    });

    test('compactPendingNotebookOps cancels add_stroke+delete_stroke and coalesces repeated page_meta/upsert_object', () {
      final ops = [
        NotebookOp(
          clientOpId: 'op1',
          notebookId: 'nb1',
          pageId: 'p1',
          opType: 'add_stroke',
          payload: {
            'stroke': {'id': 's-ephemeral'},
          },
          createdAt: '2026-12-13T10:00:00Z',
        ),
        NotebookOp(
          clientOpId: 'op2',
          notebookId: 'nb1',
          pageId: 'p1',
          opType: 'delete_stroke',
          payload: {
            'stroke_ids': ['s-ephemeral'],
          },
          createdAt: '2026-12-13T10:00:01Z',
        ),
        NotebookOp(
          clientOpId: 'op3',
          notebookId: 'nb1',
          pageId: 'p1',
          opType: 'page_meta',
          payload: {'template': 'ruled'},
          createdAt: '2026-12-13T10:00:02Z',
        ),
        NotebookOp(
          clientOpId: 'op4',
          notebookId: 'nb1',
          pageId: 'p1',
          opType: 'page_meta',
          payload: {'is_bookmarked': true},
          createdAt: '2026-12-13T10:00:03Z',
        ),
        NotebookOp(
          clientOpId: 'op5',
          notebookId: 'nb1',
          pageId: 'p1',
          opType: 'upsert_object',
          payload: {
            'object': {'id': 'obj1', 'x': 10},
          },
          createdAt: '2026-12-13T10:00:04Z',
        ),
        NotebookOp(
          clientOpId: 'op6',
          notebookId: 'nb1',
          pageId: 'p1',
          opType: 'upsert_object',
          payload: {
            'object': {'id': 'obj1', 'x': 99},
          },
          createdAt: '2026-12-13T10:00:05Z',
        ),
      ];

      final compacted = compactPendingNotebookOps(ops);
      expect(compacted.length, 2);
      expect(compacted[0].opType, 'page_meta');
      expect(compacted[0].payload['template'], 'ruled');
      expect(compacted[0].payload['is_bookmarked'], isTrue);
      expect(compacted[1].opType, 'upsert_object');
      expect((compacted[1].payload['object'] as Map)['x'], 99);
    });

    test('mergeConflictingPages preserves strokes from BOTH devices without data loss', () {
      final local = NotebookPage(
        id: 'p1',
        notebookId: 'nb1',
        pageIndex: 0,
        updatedAt: '2026-12-13T12:00:00Z',
        ocrMarkdown: 'Local OCR',
        strokes: const [
          InkStroke(
            id: 's-local',
            tool: InkToolKind.fountainPen,
            colorArgb: 0xFF000000,
            baseWidth: 2,
            points: [],
          ),
        ],
      );
      final remote = NotebookPage(
        id: 'p1',
        notebookId: 'nb1',
        pageIndex: 0,
        updatedAt: '2026-12-13T12:05:00Z',
        structuredDocMarkdown: '# Remote Doc',
        strokes: const [
          InkStroke(
            id: 's-remote',
            tool: InkToolKind.fountainPen,
            colorArgb: 0xFF2563EB,
            baseWidth: 2,
            points: [],
          ),
        ],
      );

      final merged = mergeConflictingPages(local: local, remote: remote);
      expect(merged.strokes.map((s) => s.id).toSet(), {'s-local', 's-remote'});
      expect(merged.ocrMarkdown, 'Local OCR');
      expect(merged.structuredDocMarkdown, '# Remote Doc');
    });

    test('GoogleDriveSyncClient.syncIncremental uploads ONLY modified pages and skips unchanged pages', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final page1 = NotebookPage(
        id: 'p1',
        notebookId: 'nb1',
        pageIndex: 0,
        strokes: const [
          InkStroke(
            id: 's1',
            tool: InkToolKind.fountainPen,
            colorArgb: 0xFF1A1816,
            baseWidth: 2,
            points: [],
          ),
        ],
      );
      final page2 = NotebookPage(
        id: 'p2',
        notebookId: 'nb1',
        pageIndex: 1,
        strokes: const [],
      );
      final nb = StudioNotebook(
        id: 'nb1',
        title: 'Física',
        subjectArea: 'physics',
        pages: [page1, page2],
      );
      await db.upsertLocalNotebook(nb);

      final store = <String, String>{};
      final nameToId = <String, String>{};
      var idSeq = 1;

      final mockClient = MockClient((req) async {
        if (req.method == 'GET' && req.url.path == '/drive/v3/files') {
          return http.Response(
            jsonEncode({
              'files': [
                for (final e in nameToId.entries) {'id': e.value, 'name': e.key},
              ],
            }),
            200,
          );
        }
        if (req.method == 'GET' && req.url.path.startsWith('/drive/v3/files/')) {
          final id = req.url.pathSegments.last;
          return http.Response(store[id] ?? '{}', 200);
        }
        if (req.method == 'POST' && req.url.path == '/upload/drive/v3/files') {
          final bodyStr = req.body;
          final parts = bodyStr.split('--kandly_drive_sync_boundary_v1');
          final metaRaw = parts[1].split('\r\n\r\n').length > 1
              ? parts[1].split('\r\n\r\n')[1]
              : parts[1].split('\n\n')[1];
          final dataRaw = parts[2].split('\r\n\r\n').length > 1
              ? parts[2].split('\r\n\r\n')[1]
              : parts[2].split('\n\n')[1];
          final meta = jsonDecode(metaRaw.trim()) as Map<String, dynamic>;
          final fid = 'file-${idSeq++}';
          nameToId[meta['name'].toString()] = fid;
          store[fid] = dataRaw.trim();
          return http.Response(jsonEncode({'id': fid}), 200);
        }
        if (req.method == 'PATCH' &&
            req.url.path.startsWith('/upload/drive/v3/files/')) {
          final id = req.url.pathSegments.last;
          store[id] = req.body;
          return http.Response(jsonEncode({'id': id}), 200);
        }
        return http.Response('Not found', 404);
      });

      final drive = GoogleDriveSyncClient(client: mockClient);
      final lastHashes = <String, String>{};

      // Sync #1: both pages are new -> uploads 2 pages
      final s1 = await drive.syncIncremental(
        db: db,
        accessToken: 'tok-test',
        lastSyncedPageHashes: lastHashes,
      );
      expect(s1.uploadedPages, 2);
      expect(s1.skippedUnchangedPages, 0);

      // Sync #2: nothing changed -> uploads 0 pages, skips 2!
      final s2 = await drive.syncIncremental(
        db: db,
        accessToken: 'tok-test',
        lastSyncedPageHashes: lastHashes,
      );
      expect(s2.uploadedPages, 0);
      expect(s2.skippedUnchangedPages, 2);

      // Edit ONLY page 2 -> Sync #3 uploads 1 page, skips 1!
      final editedNb = nb.copyWith(
        pages: [
          page1,
          page2.copyWith(ocrMarkdown: 'Ecuaciones de Maxwell'),
        ],
      );
      await db.upsertLocalNotebook(editedNb);

      final s3 = await drive.syncIncremental(
        db: db,
        accessToken: 'tok-test',
        lastSyncedPageHashes: lastHashes,
      );
      expect(s3.uploadedPages, 1);
      expect(s3.skippedUnchangedPages, 1);
    });

    test('GoogleAuthService generates valid PKCE S256 pair and derives iOS reversed client ID redirect URI', () {
      final pair = GoogleAuthService.generatePkcePair();
      expect(pair.verifier.length, greaterThanOrEqualTo(43));
      expect(pair.challenge.length, greaterThanOrEqualTo(43));
      expect(pair.challenge, isNot(pair.verifier));

      final redir = GoogleAuthService.redirectForClientId(
        '123456-abc.apps.googleusercontent.com',
      );
      expect(redir.scheme, 'com.googleusercontent.apps.123456-abc');
      expect(
        redir.redirectUri,
        'com.googleusercontent.apps.123456-abc:/oauth2redirect',
      );
    });

    test('AppleVisionOcrService parses native VNRecognizeTextRequest response from MethodChannel', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      const channel = MethodChannel('com.kandly.studio/native');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'recognizeHandwritingVision') {
              return {
                'text': 'Deep Learning\nTipos -> Supervisado',
                'lines': ['Deep Learning', 'Tipos -> Supervisado'],
                'confidence': 0.94,
              };
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final service = AppleVisionOcrService();
      final res = await service.recognizePngBytes(
        Uint8List.fromList([137, 80, 78, 71]),
      );
      expect(res, isNotNull);
      expect(res!.text, contains('Deep Learning'));
      expect(res.lines.length, 2);
      expect(res.confidence, closeTo(0.94, 0.01));
    });

    testWidgets('SettingsScreen displays Local Mac QR/Bonjour card, editable reminder time picker, Apple Vision OCR toggle, and collapsed manual/AI section', (tester) async {
      tester.view.physicalSize = const Size(1280, 960);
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
            tokenStoreProvider.overrideWithValue(TokenStore()),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Simplified local-first Mac connection card replaces Google OAuth / Supabase forms
      expect(find.text('Conectar con tu Mac (Local)'), findsOneWidget);
      expect(find.text('Escanear QR de mi Mac'), findsOneWidget);
      expect(find.text('Buscar Mac en Wi-Fi'), findsOneWidget);
      expect(find.text('Conecta tu cuenta de Google'), findsNothing);
      expect(find.textContaining('OAuth Client ID'), findsNothing);
      expect(find.text('Supabase'), findsNothing);

      final verticalList = find.descendant(
        of: find.byType(ListView).first,
        matching: find.byType(Scrollable),
      ).first;

      // Collapsed manual URL & optional AI sections
      expect(find.text('Dirección local de Mac'), findsNothing);
      expect(find.text('Clave API de Gemini (BYOK · Keychain seguro)'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Ingresar dirección manual'),
        200,
        scrollable: verticalList,
      );
      await tester.ensureVisible(find.text('Ingresar dirección manual'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ingresar dirección manual'));
      await tester.pumpAndSettle();
      expect(find.text('Dirección local de Mac'), findsOneWidget);
      expect(find.text('Guardar y probar'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('IA bajo demanda (Opcional)'),
        200,
        scrollable: verticalList,
      );
      await tester.ensureVisible(find.text('IA bajo demanda (Opcional)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('IA bajo demanda (Opcional)'));
      await tester.pumpAndSettle();
      expect(find.text('Guardar clave'), findsOneWidget);
      expect(find.text('Modo 100% local (sin IA)'), findsOneWidget);
      expect(find.text('gemini-3.5-flash-lite'), findsOneWidget);
      expect(find.text('gemma-4-31b-it'), findsOneWidget);
      expect(find.text('gemma-4-26b-a4b-it'), findsOneWidget);
      expect(find.textContaining('OpenRouter'), findsNothing);
      expect(find.textContaining('Groq'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('OCR manuscrito local (Apple Vision)'),
        250,
        scrollable: verticalList,
      );
      expect(find.text('OCR manuscrito local (Apple Vision)'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Recordatorio diario'),
        250,
        scrollable: verticalList,
      );
      expect(find.text('Recordatorio diario'), findsOneWidget);
      expect(find.text('09:00'), findsOneWidget);
    });
  });
}
