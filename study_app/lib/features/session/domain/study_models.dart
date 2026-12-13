import 'package:freezed_annotation/freezed_annotation.dart';

part 'study_models.freezed.dart';
part 'study_models.g.dart';

enum BackendMode { localMac, supabaseCloud, directGemini }

@freezed
abstract class BackendConfig with _$BackendConfig {
  const BackendConfig._();

  const factory BackendConfig({
    @Default(BackendMode.localMac) BackendMode mode,
    @Default('') String localBaseUrl,
    @Default('') String supabaseUrl,
    @Default('') String supabaseAnonKey,
    @Default('') String supabaseAccessToken,
    @Default('') String supabaseRefreshToken,
    @Default(0) int supabaseTokenExpiresAtMs,
    @Default('') String supabaseUserEmail,
    @Default('') String geminiApiKey,
    @Default('gemini-2.5-flash') String geminiModel,
  }) = _BackendConfig;

  factory BackendConfig.fromJson(Map<String, dynamic> json) =>
      _$BackendConfigFromJson(json);

  bool get hasSupabaseAuth => supabaseAccessToken.trim().isNotEmpty;
  bool get hasGeminiByok => geminiApiKey.trim().isNotEmpty;

  bool isTokenExpiringSoon([int leewaySeconds = 90]) {
    if (supabaseTokenExpiresAtMs <= 0) return false;
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    return nowMs + (leewaySeconds * 1000) >= supabaseTokenExpiresAtMs;
  }
}

@freezed
abstract class RubricProposition with _$RubricProposition {
  const factory RubricProposition({
    @Default('p') String id,
    @Default('') String statement,
    @Default(true) bool required,
    @Default(0.33) double weight,
  }) = _RubricProposition;

  factory RubricProposition.fromJson(Map<String, dynamic> json) =>
      _$RubricPropositionFromJson(json);
}

@freezed
abstract class AtomicRubric with _$AtomicRubric {
  const factory AtomicRubric({
    @Default([]) List<RubricProposition> propositions,
    @JsonKey(name: 'common_misconception') @Default('') String commonMisconception,
  }) = _AtomicRubric;

  factory AtomicRubric.fromJson(Map<String, dynamic> json) =>
      _$AtomicRubricFromJson(json);
}

@freezed
abstract class StudyCard with _$StudyCard {
  const StudyCard._();

  const factory StudyCard({
    required String id,
    required String title,
    @Default('oral_synthesis') String archetype,
    @Default('en') String language,
    @Default('interdisciplinary') String subjectArea,
    @Default('') String notebookTitle,
    @Default('') String promptLatex,
    @Default('') String formalSynthesisLatex,
    @Default(AtomicRubric()) AtomicRubric atomicRubric,
    @Default([]) List<String> glossaryTerms,
    String? frontSvgUrl,
    String? backSvgUrl,
    String? frontPngUrl,
    String? backPngUrl,
    String? graphicEngine,
    @Default('active') String status,
    String? due,
    double? stability,
    double? difficulty,
    @Default(0) int reps,
    @Default(0) int lapses,
    String? notebookId,
    String? pageId,
    int? pageIndex,
    Map<String, double>? anchorBbox,
  }) = _StudyCard;

  String? get preferredFrontGraphicUrl => frontPngUrl ?? frontSvgUrl;
  String? get preferredBackGraphicUrl => backPngUrl ?? backSvgUrl;
  String? get effectiveFrontGraphicUrl => frontSvgUrl ?? frontPngUrl;
  String? get effectiveBackGraphicUrl => backSvgUrl ?? backPngUrl;

  factory StudyCard.fromApiJson(Map<String, dynamic> json) {
    final rubricMap = json['atomic_rubric'] is Map<String, dynamic>
        ? json['atomic_rubric'] as Map<String, dynamic>
        : <String, dynamic>{};
    final fsrsRaw = json['fsrs_states'];
    Map<String, dynamic>? fsrsMap;
    if (fsrsRaw is Map<String, dynamic>) {
      fsrsMap = fsrsRaw;
    } else if (fsrsRaw is List && fsrsRaw.isNotEmpty) {
      fsrsMap = fsrsRaw.first as Map<String, dynamic>;
    }
    final conceptMap = json['concepts'] as Map<String, dynamic>?;
    final nbMap = conceptMap?['notebooks'] as Map<String, dynamic>?;
    final pageMap = json['note_pages'] as Map<String, dynamic>?;

    return StudyCard(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Untitled',
      archetype: json['archetype']?.toString() ?? 'oral_synthesis',
      language: json['language']?.toString() ?? 'en',
      subjectArea:
          json['subject_area']?.toString() ??
          conceptMap?['subject_area']?.toString() ??
          'interdisciplinary',
      notebookTitle:
          json['notebook_title']?.toString() ??
          nbMap?['title']?.toString() ??
          '',
      promptLatex: json['prompt_latex']?.toString() ?? '',
      formalSynthesisLatex: json['formal_synthesis_latex']?.toString() ?? '',
      atomicRubric: AtomicRubric.fromJson(rubricMap),
      glossaryTerms: (json['glossary_terms'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      frontSvgUrl:
          json['front_svg_url']?.toString() ?? json['front_svg_path']?.toString(),
      backSvgUrl:
          json['back_svg_url']?.toString() ?? json['back_svg_path']?.toString(),
      frontPngUrl: json['front_png_url']?.toString(),
      backPngUrl: json['back_png_url']?.toString(),
      graphicEngine: json['graphic_engine']?.toString(),
      status: json['status']?.toString() ?? 'active',
      due: json['due']?.toString() ?? fsrsMap?['due']?.toString(),
      stability:
          (json['stability'] as num?)?.toDouble() ??
          (fsrsMap?['stability'] as num?)?.toDouble(),
      difficulty:
          (json['difficulty'] as num?)?.toDouble() ??
          (fsrsMap?['difficulty'] as num?)?.toDouble(),
      reps:
          (json['reps'] as num?)?.toInt() ??
          (fsrsMap?['reps'] as num?)?.toInt() ??
          0,
      lapses:
          (json['lapses'] as num?)?.toInt() ??
          (fsrsMap?['lapses'] as num?)?.toInt() ??
          0,
      notebookId:
          json['notebook_id']?.toString() ??
          conceptMap?['notebook_id']?.toString() ??
          nbMap?['id']?.toString(),
      pageId:
          json['page_id']?.toString() ??
          json['anchor_page_id']?.toString() ??
          conceptMap?['page_id']?.toString(),
      pageIndex:
          (json['page_index'] as num?)?.toInt() ??
          (pageMap?['page_index'] as num?)?.toInt(),
      anchorBbox: _parseBboxMap(json['anchor_bbox_json']),
    );
  }

  static Map<String, double>? _parseBboxMap(Object? raw) {
    if (raw is Map) {
      final x = (raw['x'] as num?)?.toDouble();
      final y = (raw['y'] as num?)?.toDouble();
      final w = (raw['width'] as num?)?.toDouble();
      final h = (raw['height'] as num?)?.toDouble();
      if (x != null && y != null && w != null && h != null) {
        return {'x': x, 'y': y, 'width': w, 'height': h};
      }
    }
    return null;
  }

  factory StudyCard.fromJson(Map<String, dynamic> json) =>
      _$StudyCardFromJson(json);
}

@freezed
abstract class PropositionResult with _$PropositionResult {
  const factory PropositionResult({
    @Default('') String id,
    @Default('missing') String status,
    @Default('') String note,
  }) = _PropositionResult;

  factory PropositionResult.fromJson(Map<String, dynamic> json) =>
      _$PropositionResultFromJson(json);
}

@freezed
abstract class EvaluationResult with _$EvaluationResult {
  const EvaluationResult._();

  const factory EvaluationResult({
    @Default('completed') String status,
    @JsonKey(name: 'proposition_results')
    @Default([])
    List<PropositionResult> propositionResults,
    @JsonKey(name: 'detected_errors') @Default([]) List<String> detectedErrors,
    @Default('') String feedback,
    @JsonKey(name: 'socratic_question') String? socraticQuestion,
    @JsonKey(name: 'suggested_rating') @Default(3) int suggestedRating,
    @JsonKey(name: 'final_rating') int? finalRating,
    @JsonKey(name: 'hypercorrection_triggered')
    @Default(false)
    bool hypercorrectionTriggered,
    @JsonKey(name: 'formal_synthesis_latex') String? formalSynthesisLatex,
    @JsonKey(name: 'next_due') String? nextDue,
    @JsonKey(name: 'transcript_text') String? transcriptText,
    @JsonKey(name: 'review_log_id') String? reviewLogId,
    double? stability,
    double? difficulty,
    int? reps,
    int? lapses,
    @Default(false) bool queuedOffline,
  }) = _EvaluationResult;

  bool get isCompleted => status == 'completed';

  factory EvaluationResult.fromJson(Map<String, dynamic> json) =>
      _$EvaluationResultFromJson(json);
}

@freezed
abstract class OverrideRatingResult with _$OverrideRatingResult {
  const factory OverrideRatingResult({
    @Default(true) bool ok,
    @JsonKey(name: 'card_id') @Default('') String cardId,
    @JsonKey(name: 'review_log_id') String? reviewLogId,
    @Default(3) int rating,
    @JsonKey(name: 'hypercorrection_triggered')
    @Default(false)
    bool hypercorrectionTriggered,
    @JsonKey(name: 'next_due') String? nextDue,
    double? stability,
    double? difficulty,
    @Default(0) int reps,
    @Default(0) int lapses,
    @Default(false) bool queuedOffline,
  }) = _OverrideRatingResult;

  factory OverrideRatingResult.fromJson(Map<String, dynamic> json) =>
      _$OverrideRatingResultFromJson(json);
}

@freezed
abstract class PencilRecognitionResult with _$PencilRecognitionResult {
  const factory PencilRecognitionResult({
    @Default('') String latex,
    @JsonKey(name: 'display_latex') @Default('') String displayLatex,
    @Default(0.9) double confidence,
  }) = _PencilRecognitionResult;

  factory PencilRecognitionResult.fromJson(Map<String, dynamic> json) =>
      _$PencilRecognitionResultFromJson(json);
}

@freezed
abstract class SubjectMastery with _$SubjectMastery {
  const factory SubjectMastery({
    @JsonKey(name: 'subject_area') required String subjectArea,
    @JsonKey(name: 'total_cards') @Default(0) int totalCards,
    @JsonKey(name: 'due_cards') @Default(0) int dueCards,
    @JsonKey(name: 'avg_stability') @Default(0.0) double avgStability,
  }) = _SubjectMastery;

  factory SubjectMastery.fromJson(Map<String, dynamic> json) =>
      _$SubjectMasteryFromJson(json);
}

@freezed
abstract class HomeMetrics with _$HomeMetrics {
  const factory HomeMetrics({
    @JsonKey(name: 'due_count') @Default(0) int dueCount,
    @JsonKey(name: 'active_total') @Default(0) int activeTotal,
    @JsonKey(name: 'backlog_count') @Default(0) int backlogCount,
    @JsonKey(name: 'released_today_count') @Default(0) int releasedTodayCount,
    @JsonKey(name: 'streak_days') @Default(0) int streakDays,
    @JsonKey(name: 'calibration_accuracy_c3') double? calibrationAccuracyC3,
    @JsonKey(name: 'calibration_c3_total') @Default(0) int calibrationC3Total,
    @JsonKey(name: 'pending_hypercorrections')
    @Default(0)
    int pendingHypercorrections,
    @JsonKey(name: 'subject_breakdown')
    @Default([])
    List<SubjectMastery> subjectBreakdown,
    @JsonKey(name: 'calibration_matrix')
    @Default({})
    Map<String, Map<String, int>> calibrationMatrix,
  }) = _HomeMetrics;

  factory HomeMetrics.fromJson(Map<String, dynamic> json) =>
      _$HomeMetricsFromJson(json);
}

@freezed
abstract class SessionOutcome with _$SessionOutcome {
  const factory SessionOutcome({
    required int totalReviewed,
    required int confidentCorrect,
    required int hypercorrectionsTriggered,
    @Default([]) List<String> hypercorrectionTitles,
    @Default([]) List<String> completedCardTitles,
  }) = _SessionOutcome;
}
