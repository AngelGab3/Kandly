import 'package:flutter_test/flutter_test.dart';
import 'package:study_app/features/session/domain/study_models.dart';

void main() {
  group('Dart <-> FastAPI OpenAPI 3.1 contract parity', () {
    test('parses CardDto and HomeMetricsResponse payloads matching openapi.json', () {
      final cardPayload = {
        'id': '11111111-1111-4111-8111-111111111111',
        'concept_id': 'c-1',
        'bridge_concept_id': null,
        'archetype': 'hypothesis_breaker',
        'language': 'en',
        'title': 'Pure State Vectors vs. Density Matrices',
        'prompt_latex': r'Why is $\ket{\psi}$ insufficient for mixed states?',
        'formal_synthesis_latex': r'Use $\rho = \sum_i p_i \ketbra{\psi_i}{\psi_i}$.',
        'atomic_rubric': {
          'propositions': [
            {
              'id': 'p1',
              'statement': 'Trace of rho^2 < 1 for mixed states',
              'required': true,
              'weight': 0.6,
            },
          ],
          'common_misconception': 'Superposition equals classical mixture',
        },
        'glossary_terms': ['density matrix'],
        'front_svg_url': null,
        'back_svg_url': '/graphics/11111111/back.svg',
        'front_png_url': null,
        'back_png_url': '/graphics/11111111/back.png',
        'graphic_engine': 'tikz',
        'status': 'active',
        'scheduled_release_date': '2026-12-12',
        'created_at': '2026-12-12T10:00:00Z',
        'due': '2026-12-12T12:00:00Z',
        'stability': 2.3065,
        'difficulty': 4.7529,
        'reps': 2,
        'lapses': 0,
        'concept_title': 'Density Operators',
        'notebook_title': 'Quantum Computing',
        'subject_area': 'physics',
      };

      final card = StudyCard.fromApiJson(cardPayload);
      expect(card.id, '11111111-1111-4111-8111-111111111111');
      expect(card.stability, closeTo(2.3065, 1e-6));
      expect(card.reps, 2);
      expect(card.effectiveBackGraphicUrl, '/graphics/11111111/back.svg');

      final metricsPayload = {
        'due_count': 3,
        'active_total': 5,
        'backlog_count': 2,
        'released_today_count': 1,
        'streak_days': 4,
        'calibration_accuracy_c3': 0.75,
        'calibration_c3_total': 4,
        'pending_hypercorrections': 1,
        'subject_breakdown': [
          {
            'subject_area': 'physics',
            'total_cards': 3,
            'due_cards': 2,
            'avg_stability': 4.5,
          },
        ],
        'calibration_matrix': {
          '3': {'recalled': 3, 'missed': 1},
        },
      };

      final metrics = HomeMetrics.fromJson(metricsPayload);
      expect(metrics.dueCount, 3);
      expect(metrics.calibrationAccuracyC3, 0.75);
      expect(metrics.subjectBreakdown.first.subjectArea, 'physics');
    });

    test('parses EvaluateResponse, OverrideRatingResponse, and PencilToLatexResponse', () {
      final evalRes = EvaluationResult.fromJson({
        'status': 'completed',
        'proposition_results': [
          {'id': 'p1', 'status': 'covered', 'note': 'Exact'},
        ],
        'detected_errors': <String>[],
        'feedback': 'Exact explanation.',
        'socratic_question': null,
        'suggested_rating': 4,
        'final_rating': 4,
        'hypercorrection_triggered': false,
        'next_due': '2026-12-20T00:00:00Z',
        'review_log_id': 'log-123',
      });
      expect(evalRes.isCompleted, isTrue);
      expect(evalRes.finalRating, 4);
      expect(evalRes.reviewLogId, 'log-123');

      final overrideRes = OverrideRatingResult.fromJson({
        'ok': true,
        'card_id': 'card-1',
        'review_log_id': 'log-123',
        'rating': 2,
        'hypercorrection_triggered': true,
        'next_due': '2026-12-12T12:05:30Z',
        'reps': 1,
        'lapses': 0,
      });
      expect(overrideRes.rating, 2);
      expect(overrideRes.hypercorrectionTriggered, isTrue);

      final pencilRes = PencilRecognitionResult.fromJson({
        'latex': r'\ket{\psi}',
        'display_latex': r'$$\ket{\psi}$$',
        'confidence': 0.97,
      });
      expect(pencilRes.latex, r'\ket{\psi}');
    });
  });
}
