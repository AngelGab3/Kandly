import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_app/core/ai/ai_provider_config.dart';
import 'package:study_app/core/ai/multi_provider_ai_client.dart';
import 'package:study_app/core/di/providers.dart';
import 'package:study_app/core/platform/apple_vision_ocr.dart';
import 'package:study_app/core/storage/app_database.dart';
import 'package:study_app/core/storage/token_store.dart';
import 'package:study_app/core/theme/app_theme.dart';
import 'package:study_app/core/widgets/kandly_adaptive_scaffold.dart';
import 'package:study_app/features/home/presentation/home_hero_cta_card.dart';
import 'package:study_app/features/notebooks/data/notebook_repository.dart';
import 'package:study_app/features/notebooks/domain/geometry_engine.dart';
import 'package:study_app/features/notebooks/domain/local_manuscript_engine.dart';
import 'package:study_app/features/notebooks/domain/notebook_models.dart';
import 'package:study_app/features/notebooks/presentation/page_canvas_view.dart';
import 'package:study_app/features/session/domain/study_models.dart';

InkStroke _lineStroke(String id, Offset a, Offset b, {int steps = 8}) {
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
  group('Kandly v4 Polish, Canvas, Local Algorithms & Multi-Provider AI', () {
    testWidgets('Mascot appears only in sidebar, not in empty HomeHeroCtaCard', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(
              body: Padding(
                padding: EdgeInsets.all(16),
                child: HomeHeroCtaCard(
                  nextCard: null,
                  dueCount: 0,
                  backlogCount: 0,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('¡Todo al día!'), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.checkmark_seal_fill), findsOneWidget);
      expect(find.byType(Image), findsNothing);

      // Sidebar keeps the single discrete brand mascot
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const KandlyAdaptiveScaffold(
              activeTab: KandlyNavTab.home,
              body: SizedBox.shrink(),
            ),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp.router(
            theme: AppTheme.light(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsOneWidget);
    });

    test('Lasso selects LaTeX & graphic objects at >= 10% overlap and ignores < 10%', () {
      const latexObj = CanvasObject(
        id: 'obj-latex',
        pageId: 'p1',
        objectType: CanvasObjectType.latex,
        x: 100,
        y: 100,
        width: 200,
        height: 100,
        data: {'latex': r'f(x) = x^2'},
      );
      const graphicObj = CanvasObject(
        id: 'obj-svg',
        pageId: 'p1',
        objectType: CanvasObjectType.svgGraphic,
        x: 400,
        y: 100,
        width: 200,
        height: 100,
        data: {'svg_content': '<svg viewBox="0 0 10 10"></svg>'},
      );

      // Only 5% overlap (10x100 on 200x100 = 5%) -> NOT selected
      final tinyHit = computeLassoSelection(
        strokes: const [],
        objects: const [latexObj, graphicObj],
        rect: const Rect.fromLTWH(100, 100, 10, 100),
      );
      expect(tinyHit.objectIds, isEmpty);

      // 15% overlap on latexObj (30x100 on 200x100 = 15%) -> SELECTED!
      final partialRectHit = computeLassoSelection(
        strokes: const [],
        objects: const [latexObj, graphicObj],
        rect: const Rect.fromLTWH(100, 100, 30, 100),
      );
      expect(partialRectHit.objectIds, contains('obj-latex'));
      expect(partialRectHit.objectIds, isNot(contains('obj-svg')));

      // Freehand polygon overlapping ~25% corner of graphicObj (without center!)
      final polyCornerHit = computeLassoSelection(
        strokes: const [],
        objects: const [latexObj, graphicObj],
        polygon: const [
          Offset(390, 90),
          Offset(495, 90),
          Offset(495, 155),
          Offset(390, 155),
        ],
      );
      expect(polyCornerHit.objectIds, contains('obj-svg'));
      expect(polyCornerHit.objectIds, isNot(contains('obj-latex')));
    });

    test('estimateTightLatexBoxSize sizes short & tall formulas compactly', () {
      final compact = estimateTightLatexBoxSize(r'f(x) = x^2');
      final tall = estimateTightLatexBoxSize(r'\int_0^1 \frac{x^2}{1 + x^3}\,dx');
      expect(compact.width, lessThan(140));
      expect(compact.height, lessThan(45));
      expect(tall.width, greaterThan(compact.width));
      expect(tall.height, greaterThan(compact.height));
    });

    testWidgets('CanvasObjectType.latex renders on transparent background on canvas', (
      tester,
    ) async {
      const page = NotebookPage(
        id: 'p1',
        notebookId: 'nb1',
        pageIndex: 0,
        objects: [
          CanvasObject(
            id: 'lx1',
            pageId: 'p1',
            objectType: CanvasObjectType.latex,
            x: 80,
            y: 120,
            width: 96,
            height: 36,
            data: {'latex': r'f(x) = x^2'},
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SizedBox(
              width: 816,
              height: 1056,
              child: PageCanvasView(
                page: page,
                toolMode: CanvasToolMode.pan,
                inkColor: const Color(0xFF1A1816),
                strokeWidth: 2.0,
                eraserRadius: 16.0,
                stylusOnly: false,
                highlighterStraightLine: true,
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
      );
      await tester.pumpAndSettle();

      // Verify transparent Container wraps the LaTeX object
      final containers = tester.widgetList<Container>(find.byType(Container));
      final hasTransparentLatexContainer = containers.any((c) {
        final d = c.decoration;
        return d is BoxDecoration && d.color == Colors.transparent;
      });
      expect(hasTransparentLatexContainer, isTrue);
    });

    test('reflowPageForOrientation keeps 1:1 when fitting and prevents clipping on Landscape -> Portrait', () {
      // Content already fits inside Portrait -> 1:1 unchanged
      final smallStroke = _lineStroke('s1', const Offset(100, 100), const Offset(300, 200));
      final fitsPage = NotebookPage(
        id: 'p1',
        notebookId: 'nb1',
        pageIndex: 0,
        orientation: PageOrientation.landscape,
        strokes: [smallStroke],
      );
      final noScale = reflowPageForOrientation(fitsPage, PageOrientation.portrait);
      expect(noScale.orientation, PageOrientation.portrait);
      expect(noScale.strokes.first.points.first.x, closeTo(100, 0.01));
      expect(noScale.strokes.first.points.last.x, closeTo(300, 0.01));

      // Content extends far right (x = 940 in 1056-wide Landscape) -> reflow keeps inside Portrait 816 width!
      final wideStroke = _lineStroke('s2', const Offset(620, 140), const Offset(960, 320));
      const wideObj = CanvasObject(
        id: 'o1',
        pageId: 'p2',
        objectType: CanvasObjectType.latex,
        x: 780,
        y: 220,
        width: 140,
        height: 44,
        data: {'latex': 'y = mx + b'},
      );
      final widePage = NotebookPage(
        id: 'p2',
        notebookId: 'nb1',
        pageIndex: 0,
        orientation: PageOrientation.landscape,
        strokes: [wideStroke],
        objects: const [wideObj],
      );

      final rotated = reflowPageForOrientation(widePage, PageOrientation.portrait);
      expect(rotated.orientation, PageOrientation.portrait);
      for (final s in rotated.strokes) {
        for (final pt in s.points) {
          expect(pt.x, greaterThanOrEqualTo(0));
          expect(pt.x, lessThanOrEqualTo(PageOrientation.portrait.width));
          expect(pt.y, greaterThanOrEqualTo(0));
          expect(pt.y, lessThanOrEqualTo(PageOrientation.portrait.height));
        }
      }
      final rotObj = rotated.objects.single;
      expect(rotObj.x + rotObj.width, lessThanOrEqualTo(PageOrientation.portrait.width));
      expect(rotObj.y + rotObj.height, lessThanOrEqualTo(PageOrientation.portrait.height));
    });

    test('AiProviderConfig restricts models to 3 Gemini/Gemma4 choices and inlines Gemma instructions', () async {
      expect(kAllowedGeminiModels, const [
        'gemini-3.5-flash-lite',
        'gemma-4-31b-it',
        'gemma-4-26b-a4b-it',
      ]);
      expect(AiProviderKind.values, [AiProviderKind.gemini]);

      final mockHttp = MockClient((req) async {
        expect(req.url.toString(), contains('models/gemma-4-31b-it:generateContent'));
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        // Gemma 4 should receive inline instructions without system_instruction or responseMimeType
        expect(body.containsKey('system_instruction'), isFalse);
        final genCfg = body['generationConfig'] as Map<String, dynamic>;
        expect(genCfg.containsKey('responseMimeType'), isFalse);
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'text':
                          '```json\n{"latex":"E = mc^2","display_latex":"\$\$E = mc^2\$\$","confidence":0.95}\n```',
                    },
                  ],
                },
              },
            ],
          }),
          200,
        );
      });

      final aiClient = MultiProviderAiClient(client: mockHttp);
      const bundle = AiProviderBundle(
        geminiApiKey: 'AIzaTestKey',
        geminiModel: 'gemma-4-31b-it',
      );
      final res = await aiClient.recognizePencil(
        bundle: bundle,
        pngBytes: Uint8List.fromList([137, 80, 78, 71]),
      );
      expect(res.latex, 'E = mc^2');
    });

    test('EditorialDocumentMode.localOnly converts pages locally without calling Gemini even with a key set', () async {
      SharedPreferences.setMockInitialValues({});
      var httpCalls = 0;
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final repo = NotebookRepository(
        db: db,
        client: MockClient((_) async {
          httpCalls++;
          throw StateError('Should never call network in localOnly mode');
        }),
        readConfig: () => const BackendConfig(
          mode: BackendMode.directGemini,
          geminiApiKey: 'AIzaShouldNotBeUsed',
          geminiModel: 'gemini-3.5-flash-lite',
        ),
        tokenStore: TokenStore(),
      );

      final yAxis = _lineStroke('ax_y', const Offset(100, 100), const Offset(100, 260));
      final xAxis = _lineStroke('ax_x', const Offset(100, 260), const Offset(280, 260));
      final diag = _lineStroke('diag', const Offset(110, 250), const Offset(270, 120));
      final nb = StudioNotebook(
        id: 'nb-local-only',
        title: 'Prueba Offline',
        subjectArea: '',
        pages: [
          NotebookPage(
            id: 'p-local-1',
            notebookId: 'nb-local-only',
            pageIndex: 0,
            strokes: [yAxis, xAxis, diag],
            objects: const [
              CanvasObject(
                id: 'o1',
                pageId: 'p-local-1',
                objectType: CanvasObjectType.latex,
                x: 40,
                y: 40,
                width: 120,
                height: 36,
                data: {'latex': 'y = mx + b'},
              ),
            ],
          ),
        ],
      );
      await db.upsertLocalNotebook(nb);

      final res = await repo.generateStructuredDocument(
        notebook: nb,
        mode: EditorialDocumentMode.localOnly,
      );
      expect(httpCalls, 0);
      expect(res.source, 'local_no_ai');
      expect(res.markdown, contains('<svg'));
      expect(res.markdown, contains('y = mx + b'));
    });

    test('LocalManuscriptEngine clusters diagrams, vectorizes SVGs, and resolves y = mx + b label collisions', () {
      // Cluster 1: Axis + arrow + diagonal plot in top-right (y=120..300)
      final yAxis = _lineStroke('ax_y', const Offset(480, 120), const Offset(480, 300));
      final xAxis = _lineStroke('ax_x', const Offset(480, 300), const Offset(680, 300));
      final diag = _lineStroke('diag', const Offset(490, 290), const Offset(660, 140));
      // Cluster 2: Small handwritten line lower on page
      final textLine = _lineStroke('hw1', const Offset(100, 460), const Offset(135, 472));

      final clusters = LocalManuscriptEngine.clusterStrokesSpatially([
        yAxis,
        xAxis,
        diag,
        textLine,
      ]);
      expect(clusters.length, 2);
      expect(
        clusters.where((c) => c.kind == StrokeClusterKind.diagram).length,
        1,
      );

      final page = NotebookPage(
        id: 'p1',
        notebookId: 'nb1',
        pageIndex: 0,
        strokes: [yAxis, xAxis, diag, textLine],
      );
      const ocr = VisionOcrResult(
        text: 'Nota de álgebra\ny = mx + b',
        lines: ['Nota de álgebra', 'y = mx + b'],
        confidence: 0.95,
        blocks: [
          VisionOcrBlock(
            text: 'Nota de álgebra',
            x: 0.12,
            y: 0.43,
            width: 0.25,
            height: 0.04,
            confidence: 0.96,
          ),
          VisionOcrBlock(
            text: 'y = mx + b',
            x: 0.68,
            y: 0.20,
            width: 0.14,
            height: 0.03,
            confidence: 0.95,
          ),
        ],
      );

      final analysis = LocalManuscriptEngine.analyzePageLocally(
        notebook: const StudioNotebook(
          id: 'nb1',
          title: 'Rectas',
          subjectArea: '',
          pages: [],
        ),
        page: page,
        ocrResult: ocr,
      );
      expect(analysis.diagramClusters.length, 1);
      expect(analysis.markdown, contains('<svg'));
      expect(analysis.markdown, contains('y = mx + b'));

      // Direct post-processor test: text placed directly on top of a diagonal line is shifted away!
      const overlappingSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 420 260">
  <line x1="100" y1="220" x2="320" y2="60" stroke="#1E1B18" stroke-width="2" />
  <text x="190" y="150" fill="#1E1B18" font-size="13">y = mx + b</text>
</svg>''';
      final fixedSvg = LocalManuscriptEngine.fixSvgLabelCollisions(
        overlappingSvg,
      );
      expect(fixedSvg, isNot(equals(overlappingSvg)));
      final xMatch = RegExp(r'x="(-?\d+(?:\.\d+)?)"').allMatches(fixedSvg).last;
      final yMatch = RegExp(r'y="(-?\d+(?:\.\d+)?)"').allMatches(fixedSvg).last;
      final newX = double.parse(xMatch.group(1)!);
      final newY = double.parse(yMatch.group(1)!);
      expect((newX - 190.0).abs() + (newY - 150.0).abs(), greaterThan(8.0));
    });
  });
}
