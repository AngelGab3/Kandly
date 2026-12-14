import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_app/app.dart';
import 'package:study_app/core/di/providers.dart';
import 'package:study_app/features/session/domain/backend_repository.dart';
import 'package:study_app/features/session/domain/study_models.dart';

class _E2EBackendRepository implements BackendRepository {
  BackendConfig _cfg = const BackendConfig(
    mode: BackendMode.localMac,
    localBaseUrl: 'http://127.0.0.1:8765',
  );

  int evaluateCalls = 0;

  static const _cards = [
    StudyCard(
      id: 'e2e-card-1',
      title: 'Teorema Espectral en Espacios de Hilbert',
      archetype: 'formal_proof_derivation',
      language: 'es',
      subjectArea: 'mathematics',
      notebookTitle: 'Mecánica Cuántica',
      promptLatex:
          r'Enuncia las condiciones bajo las cuales $A = A^\dagger$ admite base ortonormal de autovectores.',
      formalSynthesisLatex:
          r'Todo operador autoadjunto compacto (o normal finito) admite resolución espectral $A = \sum_n \lambda_n \ketbra{n}{n}$.',
      atomicRubric: AtomicRubric(
        propositions: [
          RubricProposition(
            id: 'p1',
            statement: 'Autoadjunción: A = A^\u2020.',
            required: true,
            weight: 0.5,
          ),
          RubricProposition(
            id: 'p2',
            statement: 'Base ortonormal de autoestados.',
            required: true,
            weight: 0.5,
          ),
        ],
      ),
    ),
  ];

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
    backlogCount: 2,
    releasedTodayCount: 1,
    streakDays: 5,
    calibrationAccuracyC3: 0.75,
    calibrationC3Total: 4,
    pendingHypercorrections: 1,
    subjectBreakdown: [
      SubjectMastery(
        subjectArea: 'mathematics',
        totalCards: 1,
        dueCards: 1,
        avgStability: 4.2,
      ),
    ],
  );

  @override
  Future<FetchCardsResult> fetchDueCards() async =>
      const FetchCardsResult(cards: _cards, isOffline: false);

  @override
  Future<FetchCardsResult> fetchAllCards() async =>
      const FetchCardsResult(cards: _cards, isOffline: false);

  @override
  Future<Uint8List?> fetchGraphicBytes(String urlOrStoragePath) async => null;

  @override
  Future<PencilRecognitionResult> recognizePencil({
    required Uint8List pngBytes,
    String contextHint = '',
    String? cardId,
    List<Map<String, dynamic>>? strokesJson,
  }) async => const PencilRecognitionResult(latex: r'A = A^\dagger');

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
        socraticQuestion:
            '¿Qué ocurre en dimensión infinita si el operador no es compacto ni acotado?',
        feedback: 'Falta precisar la condición espectral.',
      );
    }
    return const EvaluationResult(
      status: 'completed',
      propositionResults: [
        PropositionResult(
          id: 'p1',
          status: 'covered',
          note: 'Mencionado correctamente.',
        ),
        PropositionResult(
          id: 'p2',
          status: 'missing',
          note: 'Faltó espectro continuo en dimensión infinita.',
        ),
      ],
      detectedErrors: [
        'Confundió espectro puntual con espectro continuo en operadores no acotados.',
      ],
      feedback:
          'Buen inicio, pero el espectro no siempre es discreto en Hilbert infinito.',
      suggestedRating: 1,
      finalRating: 1,
      hypercorrectionTriggered: true,
      formalSynthesisLatex:
          r'$A = \int \lambda \, dE(\lambda)$ en la medida espectral.',
      nextDue: '2026-12-14T06:00:00Z',
    );
  }

  @override
  Future<OverrideRatingResult> overrideRating({
    required String cardId,
    required int rating,
    String? reviewLogId,
  }) async => OverrideRatingResult(cardId: cardId, rating: rating);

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
    'Full E2E session flow with TextScaler 1.35x runs overflow-free across routes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.35;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = _E2EBackendRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            backendRepositoryProvider.overrideWithValue(repo),
          ],
          child: const KandlyApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Hoy -> Library -> Ajustes -> Hoy -> Session
      expect(
        find.text('Teorema Espectral en Espacios de Hilbert'),
        findsOneWidget,
      );
      await tester.tap(find.text('Biblioteca'));
      await tester.pumpAndSettle();
      expect(find.text('Biblioteca'), findsWidgets);

      await tester.tap(find.text('Ajustes'));
      await tester.pumpAndSettle();
      expect(find.text('Reducir transparencia'), findsOneWidget);

      await tester.tap(find.text('Hoy'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Empezar sesión completa'));
      await tester.pumpAndSettle();

      // Step 1 -> Step 2
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      // Select Confidence 3 -> Step 3
      await tester.tap(find.text('Seguro'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Responder'));
      await tester.pumpAndSettle();

      // Switch to Texto, enter answer, submit Attempt 1
      await tester.tap(find.text('Texto'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).last,
        'Todo operador autoadjunto tiene eigenvalores reales.',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Evaluar'));
      await tester.pumpAndSettle();

      expect(repo.evaluateCalls, 1);
      expect(
        find.text('Profundiza un poco más (segundo intento)'),
        findsOneWidget,
      );

      // Submit Attempt 2 -> Result
      await tester.tap(find.text('Enviar segundo intento'));
      await tester.pumpAndSettle();

      expect(find.text('Revisión prioritaria'), findsOneWidget);
      expect(find.text('Síntesis formal'), findsOneWidget);

      // Finish session -> Summary
      await tester.tap(find.text('Finalizar sesión'));
      await tester.pumpAndSettle();

      expect(find.text('Sesión completada'), findsOneWidget);
      expect(find.text('Contraejemplos programados'), findsOneWidget);

      await tester.tap(find.text('Ir a Biblioteca'));
      await tester.pumpAndSettle();
      expect(
        find.text('Teorema Espectral en Espacios de Hilbert'),
        findsOneWidget,
      );
    },
  );
}
