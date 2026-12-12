import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_app/main.dart';
import 'package:study_app/models/study_models.dart';
import 'package:study_app/services/backend_service.dart';

class FakeStudyBackend implements StudyBackend {
  BackendConfig _cfg = const BackendConfig(
    mode: BackendMode.localMac,
    localBaseUrl: 'http://127.0.0.1:8765',
  );

  int evaluateCalls = 0;

  @override
  BackendConfig get config => _cfg;

  @override
  Future<void> updateConfig(BackendConfig newConfig) async {
    _cfg = newConfig;
  }

  @override
  Future<FetchCardsResult> fetchCards() async {
    return const FetchCardsResult(
      isOffline: false,
      cards: [
        StudyCard(
          id: 'card-001',
          title: 'Quantum State Representations and Operators',
          archetype: 'oral_synthesis',
          language: 'en',
          subjectArea: 'physics',
          notebookTitle: 'Quantum Computing',
          promptLatex: r'Distinguish pure states $\ket{\psi} \in \Hilb$ from mixed states.',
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
        ),
      ],
    );
  }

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
          PropositionResult(id: 'p2', status: 'missing', note: 'Missing mixed states'),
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
        PropositionResult(id: 'p2', status: 'missing', note: 'Confused operator'),
      ],
      detectedErrors: ['Missing density matrix formalism'],
      feedback: 'Recuerda el formalismo de matriz densidad.',
      suggestedRating: 1,
      hypercorrectionTriggered: true,
      formalSynthesisLatex:
          r'Mixed states require density operators $\rho = \sum_i p_i \ketbra{\psi_i}{\psi_i}$.',
      nextDue: '2026-12-13T00:00:00.000Z',
    );
  }

  @override
  Future<String?> overrideRating({
    required String cardId,
    required int rating,
  }) async {
    return '2026-12-14T00:00:00.000Z';
  }

  @override
  Future<BackendConfig> signInSupabase({
    required String supabaseUrl,
    required String anonKey,
    required String email,
    required String password,
  }) async {
    return _cfg;
  }
}

void main() {
  testWidgets(
    'enforces confidence calibration, runs 1 socratic followup, and surfaces hypercorrection',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fake = FakeStudyBackend();
      await tester.pumpWidget(MyNotesStudyApp(backend: fake));
      await tester.pumpAndSettle();

      expect(
        find.text('Quantum State Representations and Operators'),
        findsOneWidget,
      );
      expect(
        find.text('Selecciona Confianza [1 · 2 · 3] para evaluar'),
        findsOneWidget,
      );

      // Enter text without selecting confidence -> still blocked
      await tester.enterText(
        find.byType(TextField).first,
        'Los estados puros son vectores en Hilbert.',
      );
      await tester.pump();
      expect(fake.evaluateCalls, 0);

      // Select Confidence 3 and submit Attempt 1
      await tester.tap(find.text('3 · Seguro'));
      await tester.pump();
      await tester.ensureVisible(find.text('Evaluar respuesta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Evaluar respuesta'));
      await tester.pumpAndSettle();

      expect(fake.evaluateCalls, 1);
      expect(find.text('Repregunta Socrática (Intento 2 de 2)'), findsOneWidget);
      expect(
        find.text('¿Qué operador representa mezclas estadísticas?'),
        findsOneWidget,
      );

      // Submit Attempt 2 -> triggers hypercorrection + reveals synthesis & rubric
      final attempt2Btn = find.text('Enviar segundo intento (2/2)');
      await tester.ensureVisible(attempt2Btn);
      await tester.pumpAndSettle();
      await tester.tap(attempt2Btn);
      await tester.pumpAndSettle();

      expect(fake.evaluateCalls, 2);
      expect(find.text('Desglose de Rúbrica Atómica'), findsOneWidget);
      expect(find.text('Síntesis Formal'), findsOneWidget);
      expect(
        find.textContaining('Hipercorrección activada'),
        findsOneWidget,
      );
    },
  );
}
