import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_app/app.dart';
import 'package:study_app/core/di/providers.dart';
import 'package:study_app/core/theme/app_theme.dart';
import 'package:study_app/features/review/presentation/hypercorrection_banner.dart';
import 'package:study_app/features/review/presentation/rubric_breakdown_card.dart';
import 'package:study_app/features/scratchpad/presentation/math_scratchpad.dart';
import 'package:study_app/features/scratchpad/presentation/scratch_models.dart';
import 'package:study_app/features/scratchpad/presentation/scratchpad_canvas_box.dart';
import 'package:study_app/features/scratchpad/presentation/stroke_painter.dart';
import 'package:study_app/features/session/domain/backend_repository.dart';
import 'package:study_app/features/session/domain/study_models.dart';
import 'package:study_app/features/session/presentation/math_markdown_text.dart';
import 'package:study_app/features/session/presentation/study_voice_text_card.dart';
import 'package:study_app/features/session/presentation/writing_pencil_loader.dart';

class FakeBackendRepository implements BackendRepository {
  BackendConfig _cfg = const BackendConfig(
    mode: BackendMode.localMac,
    localBaseUrl: 'http://127.0.0.1:8765',
  );

  int evaluateCalls = 0;
  int overrideCalls = 0;

  static const _sampleCard = StudyCard(
    id: 'card-001',
    title: 'Quantum State Representations and Operators',
    archetype: 'oral_synthesis',
    language: 'en',
    subjectArea: 'physics',
    notebookTitle: 'Quantum Computing',
    promptLatex:
        r'Distinguish pure states $\ket{\psi} \in \Hilb$ from mixed states.',
    formalSynthesisLatex:
        r'Pure states evolve via $U\ket{\psi}$, while mixed states use $\rho = \sum_i p_i \ketbra{\psi_i}{\psi_i}$.',
    atomicRubric: AtomicRubric(
      propositions: [
        RubricProposition(
          id: 'p1',
          statement: 'Pure states are vectors in Hilbert space.',
          required: true,
          weight: 0.5,
        ),
        RubricProposition(
          id: 'p2',
          statement: 'Mixed states require density operators.',
          required: true,
          weight: 0.5,
        ),
      ],
      commonMisconception: 'Using arbitrary non-unitary matrices.',
    ),
    glossaryTerms: ['Hilbert space', 'density matrix'],
  );

  @override
  BackendConfig get config => _cfg;

  @override
  Future<void> updateConfig(BackendConfig newConfig) async => _cfg = newConfig;

  @override
  Future<bool> checkHealth() async => true;

  @override
  Future<HomeMetrics> fetchHomeMetrics() async => const HomeMetrics(
    dueCount: 1,
    activeTotal: 1,
    backlogCount: 0,
    releasedTodayCount: 1,
    streakDays: 2,
    calibrationAccuracyC3: 1.0,
    calibrationC3Total: 1,
    pendingHypercorrections: 0,
    subjectBreakdown: [
      SubjectMastery(
        subjectArea: 'physics',
        totalCards: 1,
        dueCards: 1,
        avgStability: 3.5,
      ),
    ],
  );

  @override
  Future<FetchCardsResult> fetchDueCards() async =>
      const FetchCardsResult(cards: [_sampleCard], isOffline: false);

  @override
  Future<FetchCardsResult> fetchAllCards() async =>
      const FetchCardsResult(cards: [_sampleCard], isOffline: false);

  @override
  Future<Uint8List?> fetchGraphicBytes(String urlOrStoragePath) async => null;

  @override
  Future<PencilRecognitionResult> recognizePencil({
    required Uint8List pngBytes,
    String contextHint = '',
    String? cardId,
    List<Map<String, dynamic>>? strokesJson,
  }) async {
    return const PencilRecognitionResult(
      latex: r'U^\dagger U = I',
      displayLatex: r'$$U^\dagger U = I$$',
      confidence: 0.96,
    );
  }

  @override
  Future<EvaluationResult> evaluateAnswer({
    required String cardId,
    required int confidenceLevel,
    required int attemptCount,
    String studentText = '',
    String scratchpadLatex = '',
    Uint8List? audioBytes,
    String? audioMimeType,
    String? priorSocraticQuestion,
  }) async {
    evaluateCalls++;
    if (attemptCount == 1) {
      return const EvaluationResult(
        status: 'socratic_followup',
        propositionResults: [
          PropositionResult(id: 'p1', status: 'covered', note: 'Vectors OK'),
          PropositionResult(
            id: 'p2',
            status: 'missing',
            note: 'Missing mixed states',
          ),
        ],
        detectedErrors: [],
        feedback: 'Bien en estados puros, falta el caso general.',
        socraticQuestion: '¿Qué operador representa mezclas estadísticas?',
        suggestedRating: 2,
        hypercorrectionTriggered: false,
      );
    }

    return const EvaluationResult(
      status: 'completed',
      propositionResults: [
        PropositionResult(id: 'p1', status: 'covered', note: 'Vectors OK'),
        PropositionResult(
          id: 'p2',
          status: 'missing',
          note: 'Confused operator',
        ),
      ],
      detectedErrors: ['Missing density matrix formalism'],
      feedback: 'Recuerda el formalismo de matriz densidad.',
      suggestedRating: 1,
      finalRating: 1,
      reviewLogId: 'log-f3-test',
      hypercorrectionTriggered: true,
      formalSynthesisLatex:
          r'Mixed states require density operators $\rho = \sum_i p_i \ketbra{\psi_i}{\psi_i}$.',
      nextDue: '2026-12-13T00:00:00.000Z',
    );
  }

  @override
  Future<OverrideRatingResult> overrideRating({
    required String cardId,
    required int rating,
    String? reviewLogId,
  }) async {
    overrideCalls++;
    return OverrideRatingResult(
      ok: true,
      cardId: cardId,
      reviewLogId: reviewLogId,
      rating: rating,
      hypercorrectionTriggered: false,
      nextDue: '2026-12-15T00:00:00.000Z',
      reps: 1,
    );
  }

  @override
  Future<BackendConfig> signInSupabase({
    required String supabaseUrl,
    required String anonKey,
    required String email,
    required String password,
  }) async => _cfg;

  @override
  Future<int> flushPendingQueue() async => 0;

  @override
  Future<int> pendingQueueCount() async => 0;

  @override
  Future<int> deleteCards(List<String> cardIds) async => cardIds.length;
}

void main() {
  testWidgets(
    'navigates Hoy -> Session 4 steps, runs 1 socratic followup, triggers hypercorrection, and finishes cleanly to Summary',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fake = FakeBackendRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            backendRepositoryProvider.overrideWithValue(fake),
          ],
          child: const KandlyApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Starts at Hoy with plain Spanish CTA
      expect(find.text('1 concepto para hoy · ~3 min'), findsOneWidget);
      await tester.tap(find.text('Empezar sesión completa'));
      await tester.pumpAndSettle();

      // Step 1: Question
      expect(
        find.text('Quantum State Representations and Operators'),
        findsOneWidget,
      );
      expect(find.text('Paso 1 de 4 · Pregunta'), findsOneWidget);
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      // Step 2: Confidence
      expect(find.text('Paso 2 de 4 · Confianza'), findsOneWidget);
      expect(find.text('Elige tu certeza'), findsOneWidget);
      await tester.tap(find.text('Seguro'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Responder'));
      await tester.pumpAndSettle();

      // Step 3: Answer (Pencil default on iPad viewport; switch to Texto to type)
      expect(find.text('Paso 3 de 4 · Responder'), findsOneWidget);
      await tester.tap(find.text('Texto'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).last,
        'Los estados puros son vectores en Hilbert.',
      );
      await tester.pump();
      expect(fake.evaluateCalls, 0);

      // Submit Attempt 1 -> Socratic followup
      await tester.tap(find.text('Evaluar'));
      await tester.pumpAndSettle();

      expect(fake.evaluateCalls, 1);
      expect(
        find.text('Profundiza un poco más (segundo intento)'),
        findsOneWidget,
      );

      // Submit Attempt 2 -> Step 4 Result + Priority Review (hypercorrection)
      await tester.tap(find.text('Enviar segundo intento'));
      await tester.pumpAndSettle();

      expect(fake.evaluateCalls, 2);
      expect(find.text('Paso 4 de 4 · Resultado'), findsOneWidget);
      expect(find.text('Qué cubriste'), findsOneWidget);
      expect(find.text('Síntesis formal'), findsOneWidget);
      expect(find.text('Revisión prioritaria'), findsOneWidget);

      // Override rating -> Finish session to Summary
      await tester.tap(find.text('Bien'));
      await tester.pumpAndSettle();
      expect(fake.overrideCalls, 1);

      await tester.tap(find.text('Finalizar sesión'));
      await tester.pumpAndSettle();

      expect(find.text('Sesión completada'), findsOneWidget);
      expect(find.text('1 concepto repasado'), findsOneWidget);
    },
  );

  testWidgets(
    'allows skipping answer section straight to offline self-review checklist and rating',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fake = FakeBackendRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            backendRepositoryProvider.overrideWithValue(fake),
          ],
          child: const KandlyApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Empezar sesión completa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Seguro'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Responder'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Saltar y ver respuesta'));
      await tester.pumpAndSettle();

      expect(fake.evaluateCalls, 0);
      expect(find.text('Síntesis formal'), findsOneWidget);
      expect(find.text('Puntos clave para autoevaluarte'), findsOneWidget);
      expect(find.text('Elige cómo te fue'), findsOneWidget);

      await tester.tap(find.text('Bien'));
      await tester.pumpAndSettle();
      expect(fake.overrideCalls, 1);

      await tester.tap(find.text('Finalizar sesión'));
      await tester.pumpAndSettle();
      expect(find.text('Sesión completada'), findsOneWidget);
    },
  );

  testWidgets(
    'renders upgraded scratchpad tools, eraser hit-test, voice playback controls, and writing pencil loader',
    (WidgetTester tester) async {
      // 1. Eraser hit-test geometry helper
      final stroke = ScratchStroke(
        color: Colors.black,
        baseWidth: 3.0,
        points: const [
          ScratchPoint(x: 10, y: 10, pressure: 1.0),
          ScratchPoint(x: 100, y: 10, pressure: 1.0),
        ],
      );
      expect(strokeIntersectsPoint(stroke, const Offset(55, 18), 12), isTrue);
      expect(strokeIntersectsPoint(stroke, const Offset(55, 80), 12), isFalse);

      // 2. MathScratchpad toolbar tools
      final latexCtrl = TextEditingController();
      addTearDown(latexCtrl.dispose);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            backendRepositoryProvider.overrideWithValue(FakeBackendRepository()),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: MathScratchpad(latexController: latexCtrl),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Pluma'), findsOneWidget);
      expect(find.byTooltip('Resaltador'), findsOneWidget);
      expect(find.byTooltip('Borrador'), findsOneWidget);
      expect(find.byTooltip('Deshacer trazo'), findsOneWidget);
      expect(find.byTooltip('Rehacer trazo'), findsOneWidget);
      expect(find.byTooltip('Papel: Cuadrícula'), findsOneWidget);

      await tester.tap(find.byTooltip('Papel: Cuadrícula'));
      await tester.pump();
      expect(find.byTooltip('Papel: Puntos'), findsOneWidget);

      // 3. Voice playback controls when audio bytes are recorded
      var playTaps = 0;
      var cleared = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: StudyVoicePane(
              recording: false,
              pushToTalkHold: false,
              elapsedSeconds: 4,
              recordedBytes: Uint8List(2048),
              isPlayingAudio: false,
              playbackPositionMs: 1000,
              playbackDurationMs: 4000,
              onTogglePlayAudio: () => playTaps++,
              onSeekAudio: (_) {},
              onStartHold: () {},
              onEndHold: () {},
              onToggleTap: () {},
              onClearAudio: () => cleared = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Escuchar grabación'), findsOneWidget);
      expect(find.text('00:01 / 00:04'), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Escuchar grabación'));
      expect(playTaps, 1);
      await tester.tap(find.text('Eliminar'));
      expect(cleared, isTrue);

      // 4. WritingPencilLoader & EvaluatingAnswerCard (animated & reduced motion)
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: Center(child: EvaluatingAnswerCard()),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Revisando tu respuesta...'), findsOneWidget);
      expect(find.byType(WritingPencilLoader), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: Center(child: EvaluatingAnswerCard()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Revisando tu respuesta...'), findsOneWidget);
    },
  );

  testWidgets(
    'renders inline Markdown and LaTeX cleanly inside MathMarkdownText, HypercorrectionBanner, and RubricBreakdownCard',
    (WidgetTester tester) async {
      const card = StudyCard(
        id: 'c-math-md',
        title: 'Columnas ortonormales',
        promptLatex: r'Indica $\langle e_i, e_j \rangle$.',
        formalSynthesisLatex: r'$\langle e_i, e_j \rangle = \delta_{ij}$.',
        atomicRubric: AtomicRubric(
          propositions: [
            RubricProposition(
              id: 'p1',
              statement: r'Escribe $\langle e_i, e_j \rangle = \delta_{ij}$.',
              required: true,
              weight: 1.0,
            ),
          ],
        ),
      );
      const eval = EvaluationResult(
        status: 'completed',
        feedback: r'El nombre exacto es **delta de Kronecker** ($\delta_{ij}$).',
        propositionResults: [
          PropositionResult(
            id: 'p1',
            status: 'partial',
            note: r'Falta la relación $\langle e_i, e_j \rangle = \delta_{ij}$ para $e_i$ y $e_j$.',
          ),
        ],
        detectedErrors: [
          r'Imprecisión terminológica: ($\delta_{ij}$) no se llama "croniker".',
        ],
        suggestedRating: 2,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MathMarkdownText(
                    r'El nombre exacto es **delta de Kronecker** ($\delta_{ij}$).',
                  ),
                  HypercorrectionBanner(
                    detectedErrors: [
                      r'Imprecisión terminológica: ($\delta_{ij}$) no se llama "croniker".',
                    ],
                  ),
                  RubricBreakdownCard(evaluation: eval, card: card),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Zero raw markdown markers or raw LaTeX delimiters shown in RichText plain output
      final richTexts = tester.widgetList<RichText>(find.byType(RichText));
      for (final rt in richTexts) {
        final plain = rt.text.toPlainText();
        expect(plain.contains('**'), isFalse, reason: 'Raw ** leaked in: $plain');
        expect(plain.contains(r'\delta_{ij}'), isFalse, reason: 'Raw LaTeX leaked in: $plain');
        expect(plain.contains(r'\langle'), isFalse, reason: 'Raw LaTeX leaked in: $plain');
      }

      // Math.tex widgets rendered across MathMarkdownText, HypercorrectionBanner, and RubricBreakdownCard
      expect(find.byType(Math), findsWidgets);
    },
  );

  testWidgets(
    'renders bare LaTeX, Unicode scripts, and ASCII norms from evaluator feedback without fallback text',
    (WidgetTester tester) async {
      const screenshotFeedback =
          '¡Correcto! Para toda matriz ortogonal M en R^{2×2}, la norma del vector se conserva: '
          r'||M\vec{v}|| = ||\vec{v}||. Como pequeño detalle de notación, asegúrate de que '
          r'la flecha sobre \vec{v} y la doble barra \|\cdot\| queden bien definidas en tu escritura.';

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: MathMarkdownText(screenshotFeedback),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final rt in tester.widgetList<RichText>(find.byType(RichText))) {
        final plain = rt.text.toPlainText();
        expect(plain.contains(r'\vec{v}'), isFalse, reason: 'Raw \\vec{v} leaked in: $plain');
        expect(plain.contains(r'\|\cdot\|'), isFalse, reason: 'Raw \\|\\cdot\\| leaked in: $plain');
        expect(plain.contains('R^{2×2}'), isFalse, reason: 'Raw R^{2×2} leaked in: $plain');
        expect(plain.contains('||M'), isFalse, reason: 'Raw ||M leaked in: $plain');
      }
      expect(find.byType(Math), findsNWidgets(4));
    },
  );

  testWidgets(
    'vertical stylus and touch strokes on MathScratchpad do not scroll ancestor SingleChildScrollView',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final scrollCtrl = ScrollController();
      addTearDown(scrollCtrl.dispose);

      // 1. Stylus vertical drag with stylusOnly = true
      final latex1 = TextEditingController();
      final padKey1 = GlobalKey<MathScratchpadState>();
      addTearDown(latex1.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            backendRepositoryProvider.overrideWithValue(FakeBackendRepository()),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: SingleChildScrollView(
                controller: scrollCtrl,
                child: Column(
                  children: [
                    MathScratchpad(
                      key: padKey1,
                      latexController: latex1,
                      initialStylusOnly: true,
                    ),
                    const SizedBox(height: 1200),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final stylus = await tester.startGesture(
        tester.getCenter(find.byType(ScratchpadCanvasBox)),
        kind: PointerDeviceKind.stylus,
      );
      await stylus.moveBy(const Offset(0, 120));
      await stylus.up();
      await tester.pump();

      expect(scrollCtrl.offset, 0.0);
      expect(padKey1.currentState!.hasStrokes, isTrue);

      // 2. Touch vertical drag with stylusOnly = false
      final latex2 = TextEditingController();
      final padKey2 = GlobalKey<MathScratchpadState>();
      addTearDown(latex2.dispose);
      scrollCtrl.jumpTo(0);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            backendRepositoryProvider.overrideWithValue(FakeBackendRepository()),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: SingleChildScrollView(
                controller: scrollCtrl,
                child: Column(
                  children: [
                    MathScratchpad(
                      key: padKey2,
                      latexController: latex2,
                      initialStylusOnly: false,
                    ),
                    const SizedBox(height: 1200),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final touch = await tester.startGesture(
        tester.getCenter(find.byType(ScratchpadCanvasBox)),
        kind: PointerDeviceKind.touch,
      );
      await touch.moveBy(const Offset(0, 120));
      await touch.up();
      await tester.pump();

      expect(scrollCtrl.offset, 0.0);
      expect(padKey2.currentState!.hasStrokes, isTrue);
    },
  );
}
