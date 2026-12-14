import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_app/app.dart';
import 'package:study_app/core/di/providers.dart';
import 'package:study_app/features/session/domain/backend_repository.dart';
import 'package:study_app/features/session/domain/study_models.dart';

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
}
