// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'study_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_BackendConfig _$BackendConfigFromJson(Map<String, dynamic> json) =>
    _BackendConfig(
      mode:
          $enumDecodeNullable(_$BackendModeEnumMap, json['mode']) ??
          BackendMode.localMac,
      localBaseUrl: json['localBaseUrl'] as String? ?? '',
      supabaseUrl: json['supabaseUrl'] as String? ?? '',
      supabaseAnonKey: json['supabaseAnonKey'] as String? ?? '',
      supabaseAccessToken: json['supabaseAccessToken'] as String? ?? '',
      supabaseRefreshToken: json['supabaseRefreshToken'] as String? ?? '',
      supabaseTokenExpiresAtMs:
          (json['supabaseTokenExpiresAtMs'] as num?)?.toInt() ?? 0,
      supabaseUserEmail: json['supabaseUserEmail'] as String? ?? '',
      geminiApiKey: json['geminiApiKey'] as String? ?? '',
      geminiModel: json['geminiModel'] as String? ?? 'gemini-2.5-flash',
    );

Map<String, dynamic> _$BackendConfigToJson(_BackendConfig instance) =>
    <String, dynamic>{
      'mode': _$BackendModeEnumMap[instance.mode]!,
      'localBaseUrl': instance.localBaseUrl,
      'supabaseUrl': instance.supabaseUrl,
      'supabaseAnonKey': instance.supabaseAnonKey,
      'supabaseAccessToken': instance.supabaseAccessToken,
      'supabaseRefreshToken': instance.supabaseRefreshToken,
      'supabaseTokenExpiresAtMs': instance.supabaseTokenExpiresAtMs,
      'supabaseUserEmail': instance.supabaseUserEmail,
      'geminiApiKey': instance.geminiApiKey,
      'geminiModel': instance.geminiModel,
    };

const _$BackendModeEnumMap = {
  BackendMode.localMac: 'localMac',
  BackendMode.supabaseCloud: 'supabaseCloud',
  BackendMode.directGemini: 'directGemini',
};

_RubricProposition _$RubricPropositionFromJson(Map<String, dynamic> json) =>
    _RubricProposition(
      id: json['id'] as String? ?? 'p',
      statement: json['statement'] as String? ?? '',
      required: json['required'] as bool? ?? true,
      weight: (json['weight'] as num?)?.toDouble() ?? 0.33,
    );

Map<String, dynamic> _$RubricPropositionToJson(_RubricProposition instance) =>
    <String, dynamic>{
      'id': instance.id,
      'statement': instance.statement,
      'required': instance.required,
      'weight': instance.weight,
    };

_AtomicRubric _$AtomicRubricFromJson(Map<String, dynamic> json) =>
    _AtomicRubric(
      propositions:
          (json['propositions'] as List<dynamic>?)
              ?.map(
                (e) => RubricProposition.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const [],
      commonMisconception: json['common_misconception'] as String? ?? '',
    );

Map<String, dynamic> _$AtomicRubricToJson(_AtomicRubric instance) =>
    <String, dynamic>{
      'propositions': instance.propositions,
      'common_misconception': instance.commonMisconception,
    };

_StudyCard _$StudyCardFromJson(Map<String, dynamic> json) => _StudyCard(
  id: json['id'] as String,
  title: json['title'] as String,
  archetype: json['archetype'] as String? ?? 'oral_synthesis',
  language: json['language'] as String? ?? 'en',
  subjectArea: json['subjectArea'] as String? ?? 'interdisciplinary',
  notebookTitle: json['notebookTitle'] as String? ?? '',
  promptLatex: json['promptLatex'] as String? ?? '',
  formalSynthesisLatex: json['formalSynthesisLatex'] as String? ?? '',
  atomicRubric: json['atomicRubric'] == null
      ? const AtomicRubric()
      : AtomicRubric.fromJson(json['atomicRubric'] as Map<String, dynamic>),
  glossaryTerms:
      (json['glossaryTerms'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  frontSvgUrl: json['frontSvgUrl'] as String?,
  backSvgUrl: json['backSvgUrl'] as String?,
  frontPngUrl: json['frontPngUrl'] as String?,
  backPngUrl: json['backPngUrl'] as String?,
  graphicEngine: json['graphicEngine'] as String?,
  status: json['status'] as String? ?? 'active',
  due: json['due'] as String?,
  stability: (json['stability'] as num?)?.toDouble(),
  difficulty: (json['difficulty'] as num?)?.toDouble(),
  reps: (json['reps'] as num?)?.toInt() ?? 0,
  lapses: (json['lapses'] as num?)?.toInt() ?? 0,
  notebookId: json['notebookId'] as String?,
  pageId: json['pageId'] as String?,
  pageIndex: (json['pageIndex'] as num?)?.toInt(),
  anchorBbox: (json['anchorBbox'] as Map<String, dynamic>?)?.map(
    (k, e) => MapEntry(k, (e as num).toDouble()),
  ),
);

Map<String, dynamic> _$StudyCardToJson(_StudyCard instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'archetype': instance.archetype,
      'language': instance.language,
      'subjectArea': instance.subjectArea,
      'notebookTitle': instance.notebookTitle,
      'promptLatex': instance.promptLatex,
      'formalSynthesisLatex': instance.formalSynthesisLatex,
      'atomicRubric': instance.atomicRubric,
      'glossaryTerms': instance.glossaryTerms,
      'frontSvgUrl': instance.frontSvgUrl,
      'backSvgUrl': instance.backSvgUrl,
      'frontPngUrl': instance.frontPngUrl,
      'backPngUrl': instance.backPngUrl,
      'graphicEngine': instance.graphicEngine,
      'status': instance.status,
      'due': instance.due,
      'stability': instance.stability,
      'difficulty': instance.difficulty,
      'reps': instance.reps,
      'lapses': instance.lapses,
      'notebookId': instance.notebookId,
      'pageId': instance.pageId,
      'pageIndex': instance.pageIndex,
      'anchorBbox': instance.anchorBbox,
    };

_PropositionResult _$PropositionResultFromJson(Map<String, dynamic> json) =>
    _PropositionResult(
      id: json['id'] as String? ?? '',
      status: json['status'] as String? ?? 'missing',
      note: json['note'] as String? ?? '',
    );

Map<String, dynamic> _$PropositionResultToJson(_PropositionResult instance) =>
    <String, dynamic>{
      'id': instance.id,
      'status': instance.status,
      'note': instance.note,
    };

_EvaluationResult _$EvaluationResultFromJson(
  Map<String, dynamic> json,
) => _EvaluationResult(
  status: json['status'] as String? ?? 'completed',
  propositionResults:
      (json['proposition_results'] as List<dynamic>?)
          ?.map((e) => PropositionResult.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  detectedErrors:
      (json['detected_errors'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  feedback: json['feedback'] as String? ?? '',
  socraticQuestion: json['socratic_question'] as String?,
  suggestedRating: (json['suggested_rating'] as num?)?.toInt() ?? 3,
  finalRating: (json['final_rating'] as num?)?.toInt(),
  hypercorrectionTriggered: json['hypercorrection_triggered'] as bool? ?? false,
  formalSynthesisLatex: json['formal_synthesis_latex'] as String?,
  nextDue: json['next_due'] as String?,
  transcriptText: json['transcript_text'] as String?,
  reviewLogId: json['review_log_id'] as String?,
  stability: (json['stability'] as num?)?.toDouble(),
  difficulty: (json['difficulty'] as num?)?.toDouble(),
  reps: (json['reps'] as num?)?.toInt(),
  lapses: (json['lapses'] as num?)?.toInt(),
  queuedOffline: json['queuedOffline'] as bool? ?? false,
);

Map<String, dynamic> _$EvaluationResultToJson(_EvaluationResult instance) =>
    <String, dynamic>{
      'status': instance.status,
      'proposition_results': instance.propositionResults,
      'detected_errors': instance.detectedErrors,
      'feedback': instance.feedback,
      'socratic_question': instance.socraticQuestion,
      'suggested_rating': instance.suggestedRating,
      'final_rating': instance.finalRating,
      'hypercorrection_triggered': instance.hypercorrectionTriggered,
      'formal_synthesis_latex': instance.formalSynthesisLatex,
      'next_due': instance.nextDue,
      'transcript_text': instance.transcriptText,
      'review_log_id': instance.reviewLogId,
      'stability': instance.stability,
      'difficulty': instance.difficulty,
      'reps': instance.reps,
      'lapses': instance.lapses,
      'queuedOffline': instance.queuedOffline,
    };

_OverrideRatingResult _$OverrideRatingResultFromJson(
  Map<String, dynamic> json,
) => _OverrideRatingResult(
  ok: json['ok'] as bool? ?? true,
  cardId: json['card_id'] as String? ?? '',
  reviewLogId: json['review_log_id'] as String?,
  rating: (json['rating'] as num?)?.toInt() ?? 3,
  hypercorrectionTriggered: json['hypercorrection_triggered'] as bool? ?? false,
  nextDue: json['next_due'] as String?,
  stability: (json['stability'] as num?)?.toDouble(),
  difficulty: (json['difficulty'] as num?)?.toDouble(),
  reps: (json['reps'] as num?)?.toInt() ?? 0,
  lapses: (json['lapses'] as num?)?.toInt() ?? 0,
  queuedOffline: json['queuedOffline'] as bool? ?? false,
);

Map<String, dynamic> _$OverrideRatingResultToJson(
  _OverrideRatingResult instance,
) => <String, dynamic>{
  'ok': instance.ok,
  'card_id': instance.cardId,
  'review_log_id': instance.reviewLogId,
  'rating': instance.rating,
  'hypercorrection_triggered': instance.hypercorrectionTriggered,
  'next_due': instance.nextDue,
  'stability': instance.stability,
  'difficulty': instance.difficulty,
  'reps': instance.reps,
  'lapses': instance.lapses,
  'queuedOffline': instance.queuedOffline,
};

_PencilRecognitionResult _$PencilRecognitionResultFromJson(
  Map<String, dynamic> json,
) => _PencilRecognitionResult(
  latex: json['latex'] as String? ?? '',
  displayLatex: json['display_latex'] as String? ?? '',
  confidence: (json['confidence'] as num?)?.toDouble() ?? 0.9,
);

Map<String, dynamic> _$PencilRecognitionResultToJson(
  _PencilRecognitionResult instance,
) => <String, dynamic>{
  'latex': instance.latex,
  'display_latex': instance.displayLatex,
  'confidence': instance.confidence,
};

_SubjectMastery _$SubjectMasteryFromJson(Map<String, dynamic> json) =>
    _SubjectMastery(
      subjectArea: json['subject_area'] as String,
      totalCards: (json['total_cards'] as num?)?.toInt() ?? 0,
      dueCards: (json['due_cards'] as num?)?.toInt() ?? 0,
      avgStability: (json['avg_stability'] as num?)?.toDouble() ?? 0.0,
    );

Map<String, dynamic> _$SubjectMasteryToJson(_SubjectMastery instance) =>
    <String, dynamic>{
      'subject_area': instance.subjectArea,
      'total_cards': instance.totalCards,
      'due_cards': instance.dueCards,
      'avg_stability': instance.avgStability,
    };

_HomeMetrics _$HomeMetricsFromJson(Map<String, dynamic> json) => _HomeMetrics(
  dueCount: (json['due_count'] as num?)?.toInt() ?? 0,
  activeTotal: (json['active_total'] as num?)?.toInt() ?? 0,
  backlogCount: (json['backlog_count'] as num?)?.toInt() ?? 0,
  releasedTodayCount: (json['released_today_count'] as num?)?.toInt() ?? 0,
  streakDays: (json['streak_days'] as num?)?.toInt() ?? 0,
  calibrationAccuracyC3: (json['calibration_accuracy_c3'] as num?)?.toDouble(),
  calibrationC3Total: (json['calibration_c3_total'] as num?)?.toInt() ?? 0,
  pendingHypercorrections:
      (json['pending_hypercorrections'] as num?)?.toInt() ?? 0,
  subjectBreakdown:
      (json['subject_breakdown'] as List<dynamic>?)
          ?.map((e) => SubjectMastery.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  calibrationMatrix:
      (json['calibration_matrix'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, Map<String, int>.from(e as Map)),
      ) ??
      const {},
);

Map<String, dynamic> _$HomeMetricsToJson(_HomeMetrics instance) =>
    <String, dynamic>{
      'due_count': instance.dueCount,
      'active_total': instance.activeTotal,
      'backlog_count': instance.backlogCount,
      'released_today_count': instance.releasedTodayCount,
      'streak_days': instance.streakDays,
      'calibration_accuracy_c3': instance.calibrationAccuracyC3,
      'calibration_c3_total': instance.calibrationC3Total,
      'pending_hypercorrections': instance.pendingHypercorrections,
      'subject_breakdown': instance.subjectBreakdown,
      'calibration_matrix': instance.calibrationMatrix,
    };
