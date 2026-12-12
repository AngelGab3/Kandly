enum BackendMode { localMac, supabaseCloud }

class BackendConfig {
  const BackendConfig({
    this.mode = BackendMode.localMac,
    this.localBaseUrl = '',
    this.supabaseUrl = '',
    this.supabaseAnonKey = '',
    this.supabaseAccessToken = '',
    this.supabaseUserEmail = '',
  });

  final BackendMode mode;
  final String localBaseUrl;
  final String supabaseUrl;
  final String supabaseAnonKey;
  final String supabaseAccessToken;
  final String supabaseUserEmail;

  BackendConfig copyWith({
    BackendMode? mode,
    String? localBaseUrl,
    String? supabaseUrl,
    String? supabaseAnonKey,
    String? supabaseAccessToken,
    String? supabaseUserEmail,
  }) {
    return BackendConfig(
      mode: mode ?? this.mode,
      localBaseUrl: localBaseUrl ?? this.localBaseUrl,
      supabaseUrl: supabaseUrl ?? this.supabaseUrl,
      supabaseAnonKey: supabaseAnonKey ?? this.supabaseAnonKey,
      supabaseAccessToken: supabaseAccessToken ?? this.supabaseAccessToken,
      supabaseUserEmail: supabaseUserEmail ?? this.supabaseUserEmail,
    );
  }

  Map<String, dynamic> toJson() => {
    'mode': mode.name,
    'localBaseUrl': localBaseUrl,
    'supabaseUrl': supabaseUrl,
    'supabaseAnonKey': supabaseAnonKey,
    'supabaseAccessToken': supabaseAccessToken,
    'supabaseUserEmail': supabaseUserEmail,
  };

  factory BackendConfig.fromJson(Map<String, dynamic> json) {
    final modeStr = json['mode'] as String? ?? 'localMac';
    return BackendConfig(
      mode: modeStr == 'supabaseCloud'
          ? BackendMode.supabaseCloud
          : BackendMode.localMac,
      localBaseUrl: json['localBaseUrl'] as String? ?? '',
      supabaseUrl: json['supabaseUrl'] as String? ?? '',
      supabaseAnonKey: json['supabaseAnonKey'] as String? ?? '',
      supabaseAccessToken: json['supabaseAccessToken'] as String? ?? '',
      supabaseUserEmail: json['supabaseUserEmail'] as String? ?? '',
    );
  }
}

class RubricProposition {
  const RubricProposition({
    required this.id,
    required this.statement,
    required this.required,
    required this.weight,
  });

  final String id;
  final String statement;
  final bool required;
  final double weight;

  factory RubricProposition.fromJson(Map<String, dynamic> json) {
    return RubricProposition(
      id: json['id']?.toString() ?? 'p',
      statement: json['statement']?.toString() ?? '',
      required: json['required'] as bool? ?? true,
      weight: (json['weight'] as num?)?.toDouble() ?? 0.33,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'statement': statement,
    'required': required,
    'weight': weight,
  };
}

class AtomicRubric {
  const AtomicRubric({
    required this.propositions,
    required this.commonMisconception,
  });

  final List<RubricProposition> propositions;
  final String commonMisconception;

  factory AtomicRubric.fromJson(Map<String, dynamic> json) {
    final rawProps = json['propositions'] as List<dynamic>? ?? const [];
    return AtomicRubric(
      propositions: rawProps
          .whereType<Map<String, dynamic>>()
          .map(RubricProposition.fromJson)
          .toList(),
      commonMisconception: json['common_misconception']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'propositions': propositions.map((p) => p.toJson()).toList(),
    'common_misconception': commonMisconception,
  };
}

class StudyCard {
  const StudyCard({
    required this.id,
    required this.title,
    required this.archetype,
    required this.language,
    required this.subjectArea,
    required this.notebookTitle,
    required this.promptLatex,
    required this.formalSynthesisLatex,
    required this.atomicRubric,
    required this.glossaryTerms,
    this.frontSvgUrl,
    this.backSvgUrl,
    this.frontPngUrl,
    this.backPngUrl,
    this.graphicEngine,
    this.status = 'active',
    this.due,
    this.reps = 0,
    this.lapses = 0,
  });

  final String id;
  final String title;
  final String archetype;
  final String language;
  final String subjectArea;
  final String notebookTitle;
  final String promptLatex;
  final String formalSynthesisLatex;
  final AtomicRubric atomicRubric;
  final List<String> glossaryTerms;
  final String? frontSvgUrl;
  final String? backSvgUrl;
  final String? frontPngUrl;
  final String? backPngUrl;
  final String? graphicEngine;
  final String status;
  final String? due;
  final int reps;
  final int lapses;

  String? get preferredFrontGraphicUrl => frontPngUrl ?? frontSvgUrl;
  String? get preferredBackGraphicUrl => backPngUrl ?? backSvgUrl;

  factory StudyCard.fromJson(Map<String, dynamic> json) {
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

    return StudyCard(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Untitled',
      archetype: json['archetype']?.toString() ?? 'oral_synthesis',
      language: json['language']?.toString() ?? 'en',
      subjectArea: json['subject_area']?.toString() ??
          conceptMap?['subject_area']?.toString() ??
          'interdisciplinary',
      notebookTitle: json['notebook_title']?.toString() ??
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
      reps: (json['reps'] as num?)?.toInt() ??
          (fsrsMap?['reps'] as num?)?.toInt() ??
          0,
      lapses: (json['lapses'] as num?)?.toInt() ??
          (fsrsMap?['lapses'] as num?)?.toInt() ??
          0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'archetype': archetype,
    'language': language,
    'subject_area': subjectArea,
    'notebook_title': notebookTitle,
    'prompt_latex': promptLatex,
    'formal_synthesis_latex': formalSynthesisLatex,
    'atomic_rubric': atomicRubric.toJson(),
    'glossary_terms': glossaryTerms,
    'front_svg_url': frontSvgUrl,
    'back_svg_url': backSvgUrl,
    'front_png_url': frontPngUrl,
    'back_png_url': backPngUrl,
    'graphic_engine': graphicEngine,
    'status': status,
    'due': due,
    'reps': reps,
    'lapses': lapses,
  };
}

class PropositionResult {
  const PropositionResult({
    required this.id,
    required this.status,
    required this.note,
  });

  final String id;
  final String status; // "covered" | "partial" | "missing"
  final String note;

  factory PropositionResult.fromJson(Map<String, dynamic> json) {
    return PropositionResult(
      id: json['id']?.toString() ?? '',
      status: json['status']?.toString() ?? 'missing',
      note: json['note']?.toString() ?? '',
    );
  }
}

class EvaluationResult {
  const EvaluationResult({
    required this.status,
    required this.propositionResults,
    required this.detectedErrors,
    required this.feedback,
    required this.suggestedRating,
    required this.hypercorrectionTriggered,
    this.socraticQuestion,
    this.formalSynthesisLatex,
    this.nextDue,
    this.transcriptText,
  });

  final String status; // "socratic_followup" | "completed"
  final List<PropositionResult> propositionResults;
  final List<String> detectedErrors;
  final String feedback;
  final String? socraticQuestion;
  final int suggestedRating;
  final bool hypercorrectionTriggered;
  final String? formalSynthesisLatex;
  final String? nextDue;
  final String? transcriptText;

  bool get isCompleted => status == 'completed';

  factory EvaluationResult.fromJson(Map<String, dynamic> json) {
    final rawProps =
        json['proposition_results'] as List<dynamic>? ?? const [];
    final rawErrors = json['detected_errors'] as List<dynamic>? ?? const [];
    return EvaluationResult(
      status: json['status']?.toString() ?? 'completed',
      propositionResults: rawProps
          .whereType<Map<String, dynamic>>()
          .map(PropositionResult.fromJson)
          .toList(),
      detectedErrors: rawErrors.map((e) => e.toString()).toList(),
      feedback: json['feedback']?.toString() ?? '',
      socraticQuestion: json['socratic_question']?.toString(),
      suggestedRating: (json['suggested_rating'] as num?)?.toInt() ?? 3,
      hypercorrectionTriggered:
          json['hypercorrection_triggered'] as bool? ?? false,
      formalSynthesisLatex: json['formal_synthesis_latex']?.toString(),
      nextDue: json['next_due']?.toString(),
      transcriptText: json['transcript_text']?.toString(),
    );
  }
}

class PencilRecognitionResult {
  const PencilRecognitionResult({
    required this.latex,
    required this.displayLatex,
    required this.confidence,
  });

  final String latex;
  final String displayLatex;
  final double confidence;

  factory PencilRecognitionResult.fromJson(Map<String, dynamic> json) {
    return PencilRecognitionResult(
      latex: json['latex']?.toString() ?? '',
      displayLatex: json['display_latex']?.toString() ?? '',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.9,
    );
  }
}
