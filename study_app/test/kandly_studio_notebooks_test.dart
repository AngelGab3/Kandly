import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_app/core/di/providers.dart';
import 'package:study_app/core/platform/file_picker_helper.dart';
import 'package:study_app/core/storage/app_database.dart';
import 'package:study_app/core/storage/graphic_cache_store.dart';
import 'package:study_app/core/theme/app_theme.dart';
import 'package:study_app/features/notebooks/data/lecture_audio_player.dart';
import 'package:study_app/features/notebooks/data/notebook_repository.dart';
import 'package:study_app/features/notebooks/domain/command_stack.dart';
import 'package:study_app/features/notebooks/domain/geometry_engine.dart';
import 'package:study_app/features/notebooks/domain/notebook_models.dart';
import 'package:study_app/features/notebooks/presentation/notebook_editor_screen.dart';
import 'package:study_app/features/notebooks/presentation/notebooks_home_screen.dart';
import 'package:study_app/features/notebooks/presentation/page_canvas_view.dart';
import 'package:study_app/features/review/presentation/formal_synthesis_card.dart';
import 'package:study_app/features/session/domain/study_models.dart';

InkStroke _makeLineStroke(
  String id,
  Offset start,
  Offset end, {
  int steps = 10,
  InkToolKind tool = InkToolKind.fountainPen,
  int? audioStartMs,
}) {
  final pts = <InkPoint>[];
  for (var i = 0; i <= steps; i++) {
    final t = i / steps;
    pts.add(
      InkPoint(
        x: start.dx + (end.dx - start.dx) * t,
        y: start.dy + (end.dy - start.dy) * t,
        pressure: 1.0,
        timestampMs: i * 10,
        audioOffsetMs: audioStartMs != null ? audioStartMs + i * 20 : null,
      ),
    );
  }
  return InkStroke(
    id: id,
    tool: tool,
    colorArgb: 0xFF1A1816,
    baseWidth: 2.5,
    audioStartMs: audioStartMs,
    points: pts,
  );
}

void main() {
  group('Kandly Studio Geometric Stroke Engine', () {
    test('SpatialStrokeIndex handles 1500+ strokes with instant localized queries', () {
      final index = SpatialStrokeIndex(cellSize: 64.0);
      final strokes = <InkStroke>[];
      for (var i = 0; i < 1500; i++) {
        final col = (i % 30) * 26.0;
        final row = (i ~/ 30) * 20.0;
        strokes.add(
          _makeLineStroke(
            's_$i',
            Offset(col, row),
            Offset(col + 15, row + 10),
            steps: 2,
          ),
        );
      }
      index.rebuild(strokes);
      final nearby = index.queryPoint(const Offset(10, 10), 12.0);
      expect(nearby, isNotEmpty);
      expect(nearby.length, lessThan(25));
      expect(nearby.any((s) => s.id == 's_0'), isTrue);
    });

    test('Vector eraser respects highlighterOnly filter', () {
      final pen = _makeLineStroke('pen1', const Offset(100, 100), const Offset(200, 100));
      final hl = _makeLineStroke(
        'hl1',
        const Offset(100, 100),
        const Offset(200, 100),
        tool: InkToolKind.highlighter,
      );
      final index = SpatialStrokeIndex()..rebuild([pen, hl]);

      final hlOnly = vectorEraseHitIds(
        index: index,
        center: const Offset(150, 100),
        radius: 12.0,
        highlighterOnly: true,
      );
      expect(hlOnly, equals({'hl1'}));

      final both = vectorEraseHitIds(
        index: index,
        center: const Offset(150, 100),
        radius: 12.0,
        highlighterOnly: false,
      );
      expect(both, equals({'pen1', 'hl1'}));
    });

    test('Precision partial eraser geometrically slices a stroke into 2 clean sub-strokes', () {
      final line = _makeLineStroke(
        'st_long',
        const Offset(50, 200),
        const Offset(350, 200),
        steps: 30,
      );
      final index = SpatialStrokeIndex()..rebuild([line]);
      var seq = 0;
      final outcome = partialEraseStrokes(
        index: index,
        center: const Offset(200, 200),
        radius: 25.0,
        nextId: () => 'piece_${seq++}',
      );

      expect(outcome.hasChanges, isTrue);
      expect(outcome.removedStrokeIds, equals(['st_long']));
      expect(outcome.addedStrokes.length, 2);

      // Left piece stays strictly <= ~175, right piece starts strictly >= ~225
      final leftMaxX = outcome.addedStrokes.first.points
          .map((p) => p.x)
          .reduce(math.max);
      final rightMinX = outcome.addedStrokes.last.points
          .map((p) => p.x)
          .reduce(math.min);
      expect(leftMaxX, lessThan(180.0));
      expect(rightMinX, greaterThan(220.0));
    });

    test('Lasso polygon & rect selection captures both strokes and canvas objects + transforms', () {
      final sIn = _makeLineStroke('in1', const Offset(110, 110), const Offset(160, 150));
      final sOut = _makeLineStroke('out1', const Offset(500, 500), const Offset(540, 520));
      const objIn = CanvasObject(
        id: 'tex1',
        pageId: 'p1',
        objectType: CanvasObjectType.latex,
        x: 120,
        y: 120,
        width: 80,
        height: 40,
        data: {'latex': r'\nabla \cdot E = 0'},
      );
      const poly = [
        Offset(90, 90),
        Offset(240, 90),
        Offset(240, 220),
        Offset(90, 220),
      ];
      final sel = computeLassoSelection(
        strokes: [sIn, sOut],
        objects: const [objIn],
        polygon: poly,
      );
      expect(sel.strokeIds, equals({'in1'}));
      expect(sel.objectIds, equals({'tex1'}));
      expect(sel.boundingBox.isEmpty, isFalse);

      final translated = transformStrokes([sIn], delta: const Offset(40, 30));
      expect(translated.first.points.first.x, closeTo(150.0, 0.01));
      expect(translated.first.points.first.y, closeTo(140.0, 0.01));
    });

    test('Hold-to-Snap recognizes straight line, circle, rectangle, and 2D axes', () {
      var seq = 0;
      String nextId() => 'sh_${seq++}';

      // 1. Straight line
      final lineRaw = _makeLineStroke('l1', const Offset(50, 100), const Offset(350, 104));
      final lineMatch = recognizeHoldToSnapShape(lineRaw, nextId: nextId);
      expect(lineMatch, isNotNull);
      expect(lineMatch!.kind, AutoShapeKind.line);

      // 2. Circle
      final circlePts = <InkPoint>[];
      for (var i = 0; i <= 40; i++) {
        final a = 2 * math.pi * i / 40;
        circlePts.add(
          InkPoint(x: 300 + 80 * math.cos(a), y: 300 + 80 * math.sin(a)),
        );
      }
      final circleMatch = recognizeHoldToSnapShape(
        InkStroke(
          id: 'c1',
          tool: InkToolKind.fountainPen,
          colorArgb: 0xFF1A1816,
          baseWidth: 2.5,
          points: circlePts,
        ),
        nextId: nextId,
      );
      expect(circleMatch, isNotNull);
      expect(circleMatch!.kind, AutoShapeKind.circle);

      // 3. 2D Cartesian axes (L-shape orthogonal stroke)
      final axesPts = <InkPoint>[
        for (var i = 0; i <= 10; i++) InkPoint(x: 100, y: 100 + i * 16.0),
        for (var i = 1; i <= 10; i++) InkPoint(x: 100 + i * 18.0, y: 260),
      ];
      final axesMatch = recognizeHoldToSnapShape(
        InkStroke(
          id: 'ax1',
          tool: InkToolKind.fountainPen,
          colorArgb: 0xFF1A1816,
          baseWidth: 2.5,
          points: axesPts,
        ),
        nextId: nextId,
      );
      expect(axesMatch, isNotNull);
      expect(axesMatch!.kind, AutoShapeKind.axes2D);
      expect(axesMatch.strokes.length, 4); // 2 axes + 2 stealth arrowheads
    });

    test('Ruler snapping and Lecture Audio tap-to-seek locate exact geometry/timestamp', () {
      const ruler = RulerOverlayState(
        visible: true,
        center: Offset(300, 300),
        angleRadians: 0.0,
        length: 400,
        thickness: 50,
      );
      final snapped = ruler.snapPointIfNearEdge(const Offset(320, 268));
      expect(snapped.dx, closeTo(320.0, 0.01));
      expect(snapped.dy, closeTo(275.0, 0.01));

      final audioStroke = _makeLineStroke(
        'aud1',
        const Offset(100, 400),
        const Offset(240, 400),
        audioStartMs: 14500,
      );
      final index = SpatialStrokeIndex()..rebuild([audioStroke]);
      final foundMs = findStrokeAudioTimestampAt(
        index: index,
        tapPoint: const Offset(102, 402),
      );
      expect(foundMs, isNotNull);
      expect(foundMs!, greaterThanOrEqualTo(14500));
    });
  });

  group('CommandStack & Offline-First Drift NotebookRepository', () {
    test('PageCommandStack executes, undoes, redoes, and emits delta ops', () {
      final stack = PageCommandStack();
      const page = NotebookPage(
        id: 'p1',
        notebookId: 'nb1',
        pageIndex: 0,
      );
      final st = _makeLineStroke('st1', const Offset(10, 10), const Offset(80, 40));
      final exec = stack.execute(page, PageCommands.addStroke('nb1', 'p1', st));
      expect(exec.page.strokes.length, 1);
      expect(exec.ops.single.opType, 'add_stroke');
      expect(stack.canUndo, isTrue);

      final undone = stack.undo(exec.page);
      expect(undone, isNotNull);
      expect(undone!.page.strokes, isEmpty);
      expect(undone.ops.single.opType, 'delete_stroke');
      expect(stack.canRedo, isTrue);

      final redone = stack.redo(undone.page);
      expect(redone, isNotNull);
      expect(redone!.page.strokes.length, 1);
    });

    test('NotebookRepository saves offline in Drift and flushes delta ops when LAN Mac is reachable', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      var lanOnline = false;
      final pushedOps = <Map<String, dynamic>>[];

      final mockHttp = MockClient((req) async {
        if (!lanOnline) {
          throw http.ClientException('Offline');
        }
        if (req.url.path == '/health') {
          return http.Response(jsonEncode({'ok': true}), 200);
        }
        if (req.url.path.endsWith('/ops') && req.method == 'POST') {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          final ops = (body['ops'] as List<dynamic>).cast<Map<String, dynamic>>();
          pushedOps.addAll(ops);
          return http.Response(
            jsonEncode({
              'ok': true,
              'notebook_id': 'nb',
              'applied_count': ops.length,
              'skipped_duplicates': 0,
              'latest_op_seq': ops.length,
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final repo = NotebookRepository(
        db: db,
        client: mockHttp,
        readConfig: () => const BackendConfig(
          mode: BackendMode.localMac,
          localBaseUrl: 'http://127.0.0.1:8765',
        ),
      );

      // Offline notebook creation works immediately in Drift
      final nb = await repo.createNotebook(
        title: 'Álgebra Tensorial',
        subjectArea: 'mathematics',
        defaultTemplate: PaperTemplate.cornell,
      );
      expect(nb.pages.length, 1);
      expect(nb.pages.first.width, kLetterPortraitWidth);
      expect(nb.pages.first.height, kLetterPortraitHeight);

      final stroke = _makeLineStroke('s_off', const Offset(40, 80), const Offset(200, 90));
      final updatedPage = nb.pages.first.copyWith(
        strokes: [stroke],
        ocrMarkdown: 'Teorema de Ricci y tensor métrico',
      );
      await repo.savePageAndEnqueueOps(
        notebook: nb.copyWith(pages: [updatedPage]),
        updatedPage: updatedPage,
        ops: [
          NotebookOp(
            clientOpId: 'op_offline_1',
            notebookId: nb.id,
            pageId: updatedPage.id,
            opType: 'add_stroke',
            payload: {'stroke': stroke.toJson()},
          ),
        ],
      );
      expect(await repo.pendingOpsCount(), 1);

      // Offline local semantic search finds the page
      final hits = await repo.searchHandwrittenNotes('Ricci');
      expect(hits.length, 1);
      expect(hits.first.notebookId, nb.id);

      // Reconnect to Mac LAN -> delta ops flush cleanly
      lanOnline = true;
      await repo.detectTransport(forceProbe: true);
      final flushed = await repo.flushPendingOps(notebookId: nb.id);
      expect(flushed, 1);
      expect(await repo.pendingOpsCount(), 0);
      expect(pushedOps.single['client_op_id'], 'op_offline_1');
    });

    test('PageCommandStack Do -> Undo -> Redo -> Undo mints unique clientOpIds every time', () {
      final stack = PageCommandStack();
      const page = NotebookPage(id: 'p1', notebookId: 'nb1', pageIndex: 0);
      final stroke = _makeLineStroke('s1', const Offset(10, 10), const Offset(50, 50));
      final cmd = PageCommands.addStroke('nb1', 'p1', stroke);

      final r1 = stack.execute(page, cmd);
      final r2 = stack.undo(r1.page)!;
      final r3 = stack.redo(r2.page)!;
      final r4 = stack.undo(r3.page)!;

      final opIds = {
        r1.ops.single.clientOpId,
        r2.ops.single.clientOpId,
        r3.ops.single.clientOpId,
        r4.ops.single.clientOpId,
      };
      expect(opIds.length, 4);
      expect(r3.page.strokes.length, 1);
      expect(r4.page.strokes, isEmpty);
    });

    test('Offline-created notebook uses RFC-4122 UUID, auto-registers on Mac 404, and syncs to Supabase Cloud', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final uuidRe = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );
      var lanOnline = false;
      var macRegistered = false;
      final calls = <String>[];

      final client = MockClient((req) async {
        calls.add('${req.method} ${req.url.path}');
        if (req.url.path.endsWith('/health')) {
          return lanOnline
              ? http.Response('{"ok":true}', 200)
              : throw http.ClientException('Offline');
        }
        if (req.url.path.endsWith('/ops') && req.method == 'POST') {
          if (!macRegistered) {
            return http.Response('{"detail":"Notebook not found"}', 404);
          }
          return http.Response('{"ok":true,"applied_count":1,"skipped_duplicates":0,"latest_op_seq":1}', 200);
        }
        if (req.url.path == '/notebooks' && req.method == 'POST') {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(uuidRe.hasMatch(body['notebook_id'].toString()), isTrue);
          expect((body['initial_page_ids'] as List<dynamic>).length, 1);
          macRegistered = true;
          return http.Response(jsonEncode({'id': body['notebook_id'], 'title': body['title'], 'subject_area': 'physics', 'pages': []}), 200);
        }
        if (req.url.path.contains('/rest/v1/')) {
          return http.Response('', 201);
        }
        return http.Response('{}', 200);
      });

      final repo = NotebookRepository(
        db: db,
        client: client,
        readConfig: () => const BackendConfig(
          localBaseUrl: 'http://mac.local:8765',
          supabaseUrl: 'https://demo.supabase.co',
          supabaseAnonKey: 'anon-key',
        ),
      );

      // 1. Created while Mac LAN is offline -> valid UUID v4 generated
      final nb = await repo.createNotebook(title: 'Relatividad', subjectArea: 'physics');
      expect(uuidRe.hasMatch(nb.id), isTrue);
      expect(uuidRe.hasMatch(nb.pages.first.id), isTrue);
      // Also synced metadata rows to Supabase Cloud
      expect(calls, contains('POST /rest/v1/notebooks'));
      expect(calls, contains('POST /rest/v1/note_pages'));

      // 2. Queue op offline (disconnect Supabase too via empty config? Let's test LAN 404 auto-register!)
      await db.enqueueNotebookOp(
        NotebookOp(
          clientOpId: 'op_404_retry',
          notebookId: nb.id,
          pageId: nb.pages.first.id,
          opType: 'add_stroke',
          payload: {'stroke': _makeLineStroke('s_404', const Offset(10, 10), const Offset(30, 30)).toJson()},
        ),
      );
      lanOnline = true;
      await repo.detectTransport(forceProbe: true);
      final flushed = await repo.flushPendingOps(notebookId: nb.id);
      expect(flushed, 1);
      expect(macRegistered, isTrue);
      expect(await repo.pendingOpsCount(), 0);
    });

    test('Auto-shape 3D axes recognition, control-point editing, object transforms & Supabase StudyCard anchor parsing', () {
      var seq = 0;
      String nextId() => 'ax3_${seq++}';

      // 3D axes 4-vertex gesture
      const gesture3d = InkStroke(
        id: 'g3d',
        tool: InkToolKind.fountainPen,
        colorArgb: 0xFF1A1816,
        baseWidth: 2.5,
        points: [
          InkPoint(x: 200, y: 100),
          InkPoint(x: 200, y: 220),
          InkPoint(x: 300, y: 280),
          InkPoint(x: 110, y: 280),
        ],
      );
      final match3d = recognizeHoldToSnapShape(gesture3d, nextId: nextId);
      expect(match3d, isNotNull);
      expect(match3d!.kind, AutoShapeKind.axes3D);
      expect(match3d.controlPoints.length, 4);

      // Dragging control point 1 updates shape cleanly
      final edited = rebuildAutoShapeFromControlPoints(match3d, 1, const Offset(340, 290));
      expect(edited.controlPoints[1], const Offset(340, 290));

      // Lasso object transform moves & scales CanvasObject cleanly
      const obj = CanvasObject(
        id: 'obj-1',
        pageId: 'p1',
        objectType: CanvasObjectType.latex,
        x: 100,
        y: 100,
        width: 200,
        height: 60,
      );
      final movedObjs = transformCanvasObjects([obj], delta: const Offset(25, -10), scale: 1.2);
      expect(movedObjs.single.width, closeTo(240, 0.1));
      expect(movedObjs.single.rect.center.dx, closeTo(225, 0.1));

      // Supabase PostgREST StudyCard anchor parsing
      final card = StudyCard.fromApiJson({
        'id': 'c-cloud-1',
        'title': 'Teorema de Stokes',
        'anchor_page_id': 'pg-cloud-1',
        'anchor_bbox_json': {'x': 12.0, 'y': 34.0, 'width': 200.0, 'height': 80.0},
        'concepts': {
          'subject_area': 'mathematics',
          'notebook_id': 'nb-cloud-1',
          'page_id': 'pg-cloud-1',
          'notebooks': {'id': 'nb-cloud-1', 'title': 'Cálculo Vectorial'},
        },
        'note_pages': {'page_index': 3},
      });
      expect(card.notebookId, 'nb-cloud-1');
      expect(card.pageId, 'pg-cloud-1');
      expect(card.pageIndex, 3);
      expect(card.anchorBbox?['width'], 200.0);
    });
  });

  group('Kandly Studio UI & Bidirectional FSRS Bridge Widgets', () {
    testWidgets('FormalSynthesisCard displays "Abrir en mi cuaderno" when card is anchored', (tester) async {
      const anchoredCard = StudyCard(
        id: 'card-1',
        title: 'Operador Hermítico',
        promptLatex: 'Define hermiticidad.',
        formalSynthesisLatex: r'$\hat{H}^\dagger = \hat{H}$',
        notebookId: 'nb-quantum-1',
        pageId: 'pg-0',
        pageIndex: 2,
        anchorBbox: {'x': 40, 'y': 100, 'width': 260, 'height': 90},
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: FormalSynthesisCard(card: anchoredCard),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Abrir en mi cuaderno'), findsOneWidget);
    });

    testWidgets('NotebooksHomeScreen renders cleanly in Papel Claro with US Letter actions', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final repo = NotebookRepository(
        db: db,
        client: MockClient((_) async => throw http.ClientException('Offline')),
        readConfig: () => const BackendConfig(),
      );
      await repo.createNotebook(
        title: 'Quantum Computing',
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
            home: const NotebooksHomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cuadernos'), findsWidgets);
      expect(find.text('Quantum Computing'), findsWidgets);
      expect(find.text('Importar .cnote'), findsOneWidget);
      expect(find.text('Anotar PDF'), findsOneWidget);
    });

    testWidgets('NotebookEditorScreen renders US Letter page, floating toolbar, and thumbnails sheet in Tinta Oscura', (tester) async {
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
      final nb = await repo.createNotebook(
        title: 'Mecánica Analítica',
        subjectArea: 'physics',
        defaultTemplate: PaperTemplate.axes,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
            notebookRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: NotebookEditorScreen(notebookId: nb.id),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mecánica Analítica'), findsOneWidget);
      expect(find.text('Pág. 1 de 1'), findsOneWidget);
      expect(find.byTooltip('Debe quedar al menos 1 hoja'), findsOneWidget);
      expect(find.byTooltip('Pluma estilográfica (presión)'), findsOneWidget);
      expect(find.byTooltip('Lazo'), findsOneWidget);
      expect(find.byTooltip('Historial de versiones (Time Machine)'), findsOneWidget);

      // Open page thumbnails modal
      await tester.tap(find.byTooltip('Miniaturas y plantillas de página'));
      await tester.pumpAndSettle();
      expect(find.text('Páginas Tamaño Carta'), findsOneWidget);
    });
  });

  group('Kandly Studio Round 2 Fixes (Native Bridge, Caching, Crop, Groups, Cloud Pull)', () {
    test('Native MethodChannel bridges file picker, clipboard paste, and AVAudioPlayer playback cleanly', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      const channel = MethodChannel('com.kandly.studio/native');
      final methodCalls = <String>[];
      var nativePosMs = 0;
      var nativePlaying = false;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        methodCalls.add(call.method);
        switch (call.method) {
          case 'pickFileBytes':
            return {
              'name': 'lecture.pdf',
              'bytes': Uint8List.fromList([0x25, 0x50, 0x44, 0x46]),
            };
          case 'pasteClipboardImage':
            return {
              'name': 'clipboard.png',
              'bytes': Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]),
            };
          case 'audioLoadBytes':
            return {'durationMs': 12500};
          case 'audioPlay':
            nativePlaying = true;
            return true;
          case 'audioSeek':
            final args = call.arguments as Map<Object?, Object?>;
            nativePosMs = (args['positionMs'] as int?) ?? 0;
            return nativePosMs;
          case 'audioPosition':
            return {
              'positionMs': nativePosMs,
              'durationMs': 12500,
              'isPlaying': nativePlaying,
            };
          case 'audioPause':
            nativePlaying = false;
            return true;
          case 'audioDispose':
            nativePlaying = false;
            return true;
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final picked = await pickFileBytes(extensions: ['.pdf']);
      expect(picked, isNotNull);
      expect(picked!.name, 'lecture.pdf');
      expect(picked.bytes.length, 4);

      final pasted = await pasteClipboardImageBytes();
      expect(pasted, isNotNull);
      expect(pasted!.name, 'clipboard.png');

      final player = LectureAudioPlayer.create();
      await player.loadBytes(Uint8List.fromList([1, 2, 3, 4]), 'audio/mp4');
      expect(player.durationMs, 12500);
      await player.seek(4200);
      expect(player.currentPositionMs, 4200);
      await player.play();
      expect(player.isPlaying, isTrue);
      await player.pause();
      expect(player.isPlaying, isFalse);
      player.dispose();

      expect(methodCalls, containsAll([
        'pickFileBytes',
        'pasteClipboardImage',
        'audioLoadBytes',
        'audioSeek',
        'audioPlay',
        'audioPause',
        'audioDispose',
      ]));
    });

    test('PDF background cache uses page-ID route + offline persistence and audio reloads offline across restarts', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final cacheStore = MemoryGraphicCacheStore();

      var lanOnline = true;
      final pngSample = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3]);
      final wavSample = Uint8List.fromList([
        0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x57, 0x41, 0x56, 0x45,
      ]);
      final requestedPaths = <String>[];

      final client = MockClient((req) async {
        requestedPaths.add(req.url.path);
        if (!lanOnline) throw http.ClientException('Offline');
        if (req.url.path == '/health') return http.Response('{"ok":true}', 200);
        if (req.url.path.endsWith('/pages/pg-pdf-1/pdf-background')) {
          return http.Response.bytes(pngSample, 200, headers: {'content-type': 'image/png'});
        }
        if (req.url.path.endsWith('/audio/pg-aud-1') && req.method == 'GET') {
          return http.Response.bytes(wavSample, 200, headers: {'content-type': 'audio/wav'});
        }
        return http.Response('{}', 404);
      });

      final repo = NotebookRepository(
        db: db,
        client: client,
        readConfig: () => const BackendConfig(localBaseUrl: 'http://mac.local:8765'),
        cacheStore: cacheStore,
      );

      // 1. Fetch PDF background by page ID -> populates offline GraphicCacheStore
      const pdfPage = NotebookPage(
        id: 'pg-pdf-1',
        notebookId: 'nb-1',
        pageIndex: 0,
        pdfAssetPath: 'notebooks/Math/Doc/assets/doc.pdf',
        pdfPageIndex: 0,
      );
      final bgOnline = await repo.fetchPdfPageBackgroundForPage(pdfPage);
      expect(bgOnline, equals(pngSample));
      expect(requestedPaths, contains('/notebooks/nb-1/pages/pg-pdf-1/pdf-background'));

      // 2. Simulate inserting a blank page before pdfPage (shifting pageIndex 0 -> 1) AND going offline!
      lanOnline = false;
      await repo.detectTransport(forceProbe: true);
      final shiftedPage = pdfPage.copyWith(pageIndex: 1);
      final bgOfflineAfterShift = await repo.fetchPdfPageBackgroundForPage(shiftedPage);
      expect(bgOfflineAfterShift, equals(pngSample));

      // 3. Fetch lecture audio online -> cached -> reloads offline across reopen
      lanOnline = true;
      await repo.detectTransport(forceProbe: true);
      final audioOnline = await repo.fetchPageAudio('nb-1', 'pg-aud-1');
      expect(audioOnline, isNotNull);
      expect(audioOnline!.bytes, equals(wavSample));
      expect(audioOnline.mimeType, 'audio/wav');

      lanOnline = false;
      await repo.detectTransport(forceProbe: true);
      final audioOffline = await repo.fetchPageAudio('nb-1', 'pg-aud-1');
      expect(audioOffline, isNotNull);
      expect(audioOffline!.bytes, equals(wavSample));
      expect(audioOffline.mimeType, 'audio/wav');
    });

    test('Lasso group expansion, atomic batch undo, landscape scroll offset, and page-bounded clamping', () {
      // 1. Lasso group expansion: selecting s1 captures grouped sibling s2 outside polygon
      final s1 = _makeLineStroke('s1', const Offset(100, 100), const Offset(140, 120))
          .copyWith(groupId: 'grp-theorem');
      final s2 = _makeLineStroke('s2', const Offset(400, 420), const Offset(460, 440))
          .copyWith(groupId: 'grp-theorem');
      final sOther = _makeLineStroke('s3', const Offset(600, 600), const Offset(650, 620));

      final sel = computeLassoSelection(
        strokes: [s1, s2, sOther],
        objects: const [],
        rect: const Rect.fromLTWH(80, 80, 100, 80),
      );
      expect(sel.strokeIds, equals({'s1', 's2'}));
      expect(sel.boundingBox.right, greaterThan(450.0));
      expect(sel.boundingBox.bottom, greaterThan(430.0));

      // 2. Atomic batch paste/delete executes & undoes in 1 command step
      final stack = PageCommandStack();
      const basePage = NotebookPage(id: 'p1', notebookId: 'nb1', pageIndex: 0);
      const obj = CanvasObject(
        id: 'o1',
        pageId: 'p1',
        objectType: CanvasObjectType.text,
        x: 50,
        y: 50,
        width: 120,
        height: 40,
        data: {'text': 'Lema'},
      );
      final batchCmd = PageCommands.batch(
        description: 'Pegar selección',
        commands: [
          PageCommands.replaceStrokes(
            notebookId: 'nb1',
            pageId: 'p1',
            removed: const [],
            added: [s1],
          ),
          PageCommands.upsertObject(
            notebookId: 'nb1',
            pageId: 'p1',
            nextObject: obj,
          ),
        ],
      );
      final afterPaste = stack.execute(basePage, batchCmd);
      expect(afterPaste.page.strokes.length, 1);
      expect(afterPaste.page.objects.length, 1);
      expect(stack.undoDepth, 1);

      final afterUndo = stack.undo(afterPaste.page)!;
      expect(afterUndo.page.strokes, isEmpty);
      expect(afterUndo.page.objects, isEmpty);

      // 3. Landscape-aware scroll offset calculation
      const pages = [
        NotebookPage(id: 'p0', notebookId: 'nb', pageIndex: 0, orientation: PageOrientation.portrait),
        NotebookPage(id: 'p1', notebookId: 'nb', pageIndex: 1, orientation: PageOrientation.landscape),
        NotebookPage(id: 'p2', notebookId: 'nb', pageIndex: 2, orientation: PageOrientation.portrait),
      ];
      expect(computePageScrollOffset(pages, 0), 0.0);
      expect(computePageScrollOffset(pages, 1), kLetterPortraitHeight + 24.0);
      expect(
        computePageScrollOffset(pages, 2),
        (kLetterPortraitHeight + 24.0) + (kLetterLandscapeHeight + 24.0),
      );

      // 4. Portrait vs Landscape clamping in transformCanvasObjects
      final clampedPortrait = transformCanvasObjects(
        const [obj],
        delta: const Offset(2000, 2000),
        maxPageWidth: kLetterPortraitWidth,
        maxPageHeight: kLetterPortraitHeight,
      ).single;
      expect(clampedPortrait.x + clampedPortrait.width, lessThanOrEqualTo(kLetterPortraitWidth));
      expect(clampedPortrait.y + clampedPortrait.height, lessThanOrEqualTo(kLetterPortraitHeight));
    });

    testWidgets('CanvasObjectType.image applies true OverflowBox visual edge crop with cached bytes', (tester) async {
      // Valid 1x1 PNG
      const tinyPngB64 =
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII=';
      const page = NotebookPage(
        id: 'p-img',
        notebookId: 'nb-img',
        pageIndex: 0,
        objects: [
          CanvasObject(
            id: 'img-1',
            pageId: 'p-img',
            objectType: CanvasObjectType.image,
            x: 40,
            y: 40,
            width: 200,
            height: 150,
            data: {'image_base64': tinyPngB64, 'crop_inset': 20.0},
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                child: PageCanvasView(
                  page: page,
                  toolMode: CanvasToolMode.fountainPen,
                  inkColor: Colors.black,
                  strokeWidth: 2.5,
                  stylusOnly: false,
                  highlighterStraightLine: false,
                  eraserHighlighterOnly: false,
                  ruler: const RulerOverlayState(),
                  anchors: const [],
                  isRecordingAudio: false,
                  recordingElapsedMs: 0,
                  audioPlaybackMs: null,
                  isAudioPlaying: false,
                  pdfBackgroundBytes: null,
                  highlightBbox: null,
                  selectedStrokeIds: const {},
                  selectedObjectIds: const {},
                  selectionBbox: null,
                  onStrokeCommitted: (_) {},
                  onAutoShapeCommitted: (_) {},
                  onVectorErase: (_) {},
                  onPartialErase: (_) {},
                  onLassoSelected: (_) {},
                  onLassoDragged: (_) {},
                  onTapCreateObject: (_, _) {},
                  onUpdateObject: (_) {},
                  onEditObject: (_) {},
                  onDeleteObject: (_) {},
                  onEyedropColor: (_) {},
                  onAudioTapSeek: (_) {},
                  onAnchorTapped: (_) {},
                  onRulerChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final overflow = tester.widget<OverflowBox>(find.byType(OverflowBox));
      expect(overflow.minWidth, closeTo(240.0, 0.1));
      expect(overflow.minHeight, closeTo(190.0, 0.1));
    });

    test('Bidirectional Supabase Cloud pull in loadNotebook replays delta ops and converges in Drift', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      const nbId = '33333333-4444-4555-8666-777777777777';
      const p0Id = 'aaaaaaaa-1111-4222-8333-444444444444';
      const p1Id = 'bbbbbbbb-1111-4222-8333-555555555555';

      final remoteOps = <Map<String, dynamic>>[
        {
          'op_seq': 1,
          'client_op_id': 'c_op_1',
          'notebook_id': nbId,
          'page_id': p0Id,
          'op_type': 'add_stroke',
          'payload': {
            'stroke': _makeLineStroke('st_remote_1', const Offset(20, 30), const Offset(120, 40)).toJson(),
          },
        },
        {
          'op_seq': 2,
          'client_op_id': 'c_op_2',
          'notebook_id': nbId,
          'page_id': p0Id,
          'op_type': 'upsert_object',
          'payload': {
            'object': {
              'id': 'obj_remote_1',
              'object_type': 'latex',
              'x': 50.0,
              'y': 80.0,
              'width': 220.0,
              'height': 60.0,
              'data': {'latex': r'E = \hbar \omega'},
            },
          },
        },
        {
          'op_seq': 3,
          'client_op_id': 'c_op_3',
          'notebook_id': nbId,
          'page_id': p1Id,
          'op_type': 'page_insert',
          'payload': {
            'page_id': p1Id,
            'page_index': 1,
            'orientation': 'landscape',
            'template': 'axes',
          },
        },
      ];

      const jsonHeaders = {'content-type': 'application/json; charset=utf-8'};
      final client = MockClient((req) async {
        if (req.url.host == 'mac.local') {
          throw http.ClientException('LAN unreachable');
        }
        if (req.url.path == '/rest/v1/notebooks') {
          return http.Response(
            jsonEncode([
              {
                'id': nbId,
                'title': 'Cuaderno Multi-Dispositivo',
                'subject_area': 'physics',
                'language': 'es',
                'default_template': 'dot_grid',
                'page_count': 1,
              },
            ]),
            200,
            headers: jsonHeaders,
          );
        }
        if (req.url.path == '/rest/v1/note_pages') {
          return http.Response(
            jsonEncode([
              {
                'id': p0Id,
                'notebook_id': nbId,
                'page_index': 0,
                'orientation': 'portrait',
                'template': 'dot_grid',
                'ocr_markdown': 'Energía cuántica',
              },
            ]),
            200,
            headers: jsonHeaders,
          );
        }
        if (req.url.path == '/rest/v1/notebook_objects') {
          return http.Response(jsonEncode([]), 200, headers: jsonHeaders);
        }
        if (req.url.path == '/rest/v1/notebook_ops') {
          return http.Response(jsonEncode(remoteOps), 200, headers: jsonHeaders);
        }
        return http.Response('[]', 200, headers: jsonHeaders);
      });

      final repo = NotebookRepository(
        db: db,
        client: client,
        readConfig: () => const BackendConfig(
          localBaseUrl: 'http://mac.local:8765',
          supabaseUrl: 'https://demo.supabase.co',
          supabaseAnonKey: 'anon-key',
        ),
        cacheStore: MemoryGraphicCacheStore(),
      );

      final pulled = await repo.loadNotebook(nbId);
      expect(pulled, isNotNull);
      expect(pulled!.title, 'Cuaderno Multi-Dispositivo');
      expect(pulled.pages.length, 2);
      expect(pulled.pages[0].strokes.map((s) => s.id), equals(['st_remote_1']));
      expect(pulled.pages[0].objects.single.data['latex'], r'E = \hbar \omega');
      expect(pulled.pages[1].id, p1Id);
      expect(pulled.pages[1].orientation, PageOrientation.landscape);
      expect(pulled.latestOpSeq, 3);

      // Verify persisted cleanly into local Drift DB
      final cachedInDrift = await db.loadLocalNotebookDocument(nbId);
      expect(cachedInDrift, isNotNull);
      expect(cachedInDrift!.pages.length, 2);
      expect(cachedInDrift.latestOpSeq, 3);

      // Device A appends op #4 (page_meta bookmark) -> Device B reloads and keeps inserted p1!
      remoteOps.add({
        'op_seq': 4,
        'client_op_id': 'c_op_4',
        'notebook_id': nbId,
        'page_id': p0Id,
        'op_type': 'page_meta',
        'payload': {'is_bookmarked': true},
      });
      final pulled2 = await repo.loadNotebook(nbId);
      expect(pulled2!.latestOpSeq, 4);
      expect(pulled2.pages.length, 2); // p1 MUST NOT vanish on pull #2!
      expect(pulled2.pages[0].isBookmarked, isTrue);
      expect(pulled2.pages[0].strokes.length, 1); // No duplicated stroke!
      expect(pulled2.pages[1].id, p1Id);

      // Device A deletes p1 & obj_remote_1 -> neither resurrects on pull #3 or #4
      remoteOps.addAll([
        {
          'op_seq': 5,
          'client_op_id': 'c_op_5',
          'notebook_id': nbId,
          'page_id': p0Id,
          'op_type': 'delete_object',
          'payload': {'object_id': 'obj_remote_1'},
        },
        {
          'op_seq': 6,
          'client_op_id': 'c_op_6',
          'notebook_id': nbId,
          'page_id': p1Id,
          'op_type': 'page_delete',
          'payload': {'page_id': p1Id},
        },
      ]);
      final pulled3 = await repo.loadNotebook(nbId);
      expect(pulled3!.pages.length, 1);
      expect(pulled3.pages[0].objects, isEmpty);
      final pulled4 = await repo.loadNotebook(nbId);
      expect(pulled4!.pages.length, 1);
      expect(pulled4.pages[0].objects, isEmpty);
    });

    test('Hybrid LAN -> Cloud pull preserves LAN strokes, local audio duration, and ignores Mac op_seq namespace mismatch', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      const nbId = '44444444-5555-4666-8777-888888888888';
      const p0Id = 'cccccccc-1111-4222-8333-444444444444';

      // Simulate notebook previously synced on Mac LAN with Mac SQLite latestOpSeq=50,
      // a LAN-only stroke, and locally recorded offline audioDurationMs=14500.
      await db.upsertLocalNotebook(
        StudioNotebook(
          id: nbId,
          title: 'Topología',
          subjectArea: 'mathematics',
          pageCount: 1,
          latestOpSeq: 50,
          pages: [
            NotebookPage(
              id: p0Id,
              notebookId: nbId,
              pageIndex: 0,
              audioDurationMs: 14500,
              audioAssetPath: 'local_cache://$nbId/$p0Id',
              strokes: [
                _makeLineStroke('st_lan_only', const Offset(10, 10), const Offset(50, 20)),
              ],
            ),
          ],
        ),
      );

      // Another device pushed op_seq=1 (lower than Mac's 50!) to Supabase Cloud,
      // while Postgres note_pages returns default audio_duration_ms=0.
      const jsonHeaders = {'content-type': 'application/json; charset=utf-8'};
      final client = MockClient((req) async {
        if (req.url.host == 'mac.local') throw http.ClientException('Offline');
        if (req.url.path == '/rest/v1/notebooks') {
          return http.Response(
            jsonEncode([{'id': nbId, 'title': 'Topología', 'subject_area': 'mathematics'}]),
            200,
            headers: jsonHeaders,
          );
        }
        if (req.url.path == '/rest/v1/note_pages') {
          return http.Response(
            jsonEncode([
              {
                'id': p0Id,
                'notebook_id': nbId,
                'page_index': 0,
                'orientation': 'portrait',
                'template': 'dot_grid',
                'audio_duration_ms': 0,
              },
            ]),
            200,
            headers: jsonHeaders,
          );
        }
        if (req.url.path == '/rest/v1/notebook_objects') {
          return http.Response('[]', 200, headers: jsonHeaders);
        }
        if (req.url.path == '/rest/v1/notebook_ops') {
          return http.Response(
            jsonEncode([
              {
                'op_seq': 1,
                'client_op_id': 'cloud_op_1',
                'notebook_id': nbId,
                'page_id': p0Id,
                'op_type': 'add_stroke',
                'payload': {
                  'stroke': _makeLineStroke('st_cloud_other', const Offset(100, 100), const Offset(180, 120)).toJson(),
                },
              },
            ]),
            200,
            headers: jsonHeaders,
          );
        }
        return http.Response('[]', 200, headers: jsonHeaders);
      });

      final repo = NotebookRepository(
        db: db,
        client: client,
        readConfig: () => const BackendConfig(
          localBaseUrl: 'http://mac.local:8765',
          supabaseUrl: 'https://demo.supabase.co',
          supabaseAnonKey: 'anon-key',
        ),
        cacheStore: MemoryGraphicCacheStore(),
      );

      final converged = await repo.loadNotebook(nbId);
      expect(converged, isNotNull);
      final ids = converged!.pages.single.strokes.map((s) => s.id).toSet();
      expect(ids, equals({'st_lan_only', 'st_cloud_other'}));
      expect(converged.pages.single.audioDurationMs, 14500);
    });

    test('uploadPageAudio preserves strokes written concurrently during upload & negative seek clamps to 0', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final cacheStore = MemoryGraphicCacheStore();

      const nbId = '55555555-6666-4777-8888-999999999999';
      const p0Id = 'dddddddd-1111-4222-8333-444444444444';
      await db.upsertLocalNotebook(
        const StudioNotebook(
          id: nbId,
          title: 'Física',
          subjectArea: 'physics',
          pageCount: 1,
          pages: [NotebookPage(id: p0Id, notebookId: nbId, pageIndex: 0)],
        ),
      );

      final client = MockClient((req) async {
        if (req.url.path == '/health') return http.Response('{"ok":true}', 200);
        if (req.url.path.contains('/audio/$p0Id') && req.method == 'POST') {
          // Simulate user drawing a stroke while audio upload is in-flight
          await db.upsertLocalNotebookPage(
            NotebookPage(
              id: p0Id,
              notebookId: nbId,
              pageIndex: 0,
              audioDurationMs: 5000,
              strokes: [
                _makeLineStroke('st_during_upload', const Offset(30, 30), const Offset(90, 90)),
              ],
            ),
          );
          return http.Response(
            jsonEncode({'ok': true, 'audio_asset_path': 'notebooks/Physics/Física/assets/audio/$p0Id.wav'}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response('{}', 200);
      });

      final repo = NotebookRepository(
        db: db,
        client: client,
        readConfig: () => const BackendConfig(localBaseUrl: 'http://mac.local:8765'),
        cacheStore: cacheStore,
      );

      await repo.uploadPageAudio(
        notebookId: nbId,
        pageId: p0Id,
        bytes: Uint8List.fromList([0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x57, 0x41, 0x56, 0x45]),
        mimeType: 'audio/wav',
        durationMs: 5000,
      );

      final afterUpload = await db.loadLocalNotebookDocument(nbId);
      expect(afterUpload!.pages.single.strokes.map((s) => s.id), equals(['st_during_upload']));
      expect(afterUpload.pages.single.audioAssetPath, contains('$p0Id.wav'));

      // Negative seek with durationMs == 0 clamps safely to 0 without throwing ArgumentError
      final player = LectureAudioPlayer.create();
      await player.seek(-250);
      expect(player.currentPositionMs, 0);
      player.dispose();
    });
  });
}
