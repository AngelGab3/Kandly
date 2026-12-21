import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../features/notebooks/data/notebook_exporter.dart';
import '../../features/notebooks/data/notebook_repository.dart';
import '../../features/notebooks/domain/local_flashcard_engine.dart';
import '../../features/notebooks/domain/notebook_models.dart';
import '../../features/session/domain/study_models.dart';

/// Density-calibrated card budget and archetype gates matching `studio_worker/services/flashcard_calibrator.dart`/`.py`.
class FlashcardContentBudget {
  const FlashcardContentBudget({
    required this.wordCount,
    required this.unitCount,
    required this.hasVisual,
    required this.hasConditional,
    required this.effectiveMaxCards,
    required this.isEmptySource,
  });

  final int wordCount;
  final int unitCount;
  final bool hasVisual;
  final bool hasConditional;
  final int effectiveMaxCards;
  final bool isEmptySource;
}

final RegExp _boilerplateLineRe = RegExp(
  r'^(?:#{1,3}\s+(?:P[áa]gina|Page)\s+\d+$|>\s*(?:\*\*\s*Nota\s*:?\s*\*\*\s*)?(?:Nota:\s*)?Se detectaron\s+\d+\s+trazos manuscritos.*$|>\s*\[!info\]\s*Cuaderno Kandly Studio.*$|>\s*PDF vectorial:.*$|Cuaderno:\s+.*$)',
  caseSensitive: false,
);
final RegExp _conditionalMarkerRe = RegExp(
  r'(?:\b(?:si|cuando|entonces|cumple|implica|condici[oó]n|condiciones|hip[oó]tesis|teorema|lema|proposici[oó]n|corolario|para todo|if|when|then|implies|iff|provided|theorem|lemma|proposition|corollary|hypothesis|hypotheses|for all)\b|\\delta_\{|\\forall\b|\\Rightarrow\b|\\iff\b|⇒|⇔)',
  caseSensitive: false,
);
final RegExp _mathSpanRe = RegExp(r'\$\$[\s\S]*?\$\$|\$[^$\n]+\$');
final RegExp _svgBlockRe = RegExp(r'<svg\b[\s\S]*?</svg>', caseSensitive: false);
final RegExp _supportNotePrefixRe = RegExp(
  r'^(?:>\s*)?(?:\*\*\s*)?(?:nota de apoyo|support note)\s*(?:\([^)]*\))?\s*:?\s*(?:\*\*\s*)?',
  caseSensitive: false,
);

String _stripFrontmatterForBudget(String raw) {
  final lines = raw.replaceAll('\r\n', '\n').split('\n');
  if (lines.isNotEmpty && lines.first.trim() == '---') {
    var idx = 1;
    while (idx < lines.length && lines[idx].trim() != '---') {
      idx++;
    }
    if (idx < lines.length) {
      return lines.sublist(idx + 1).join('\n');
    }
  }
  return lines.join('\n');
}

String _stripBoilerplateForBudget(String corpus) {
  final noFm = _stripFrontmatterForBudget(corpus);
  final noSvg = noFm.replaceAll(_svgBlockRe, ' ');
  final kept = <String>[];
  for (final line in noSvg.split('\n')) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed == '---' || trimmed == '***') continue;
    if (_boilerplateLineRe.hasMatch(trimmed)) continue;
    kept.add(trimmed);
  }
  return kept.join('\n');
}

/// Computes a proportional flashcard cap and real-material archetype gates for [corpus].
FlashcardContentBudget computeEffectiveCardBudget(
  String corpus,
  int requestedMax, {
  bool hasExplicitVisual = false,
}) {
  final hasSvg = corpus.toLowerCase().contains('<svg');
  final hasVisual = hasExplicitVisual || hasSvg;

  final cleaned = _stripBoilerplateForBudget(corpus);
  final units = cleaned.trim().isEmpty
      ? const <LocalStudyUnit>[]
      : LocalFlashcardEngine.parseDocumentUnits(cleaned);
  final unitCount = units.length;

  final mathCount = _mathSpanRe.allMatches(cleaned).length;
  final textOnly = cleaned
      .replaceAll(_mathSpanRe, ' ')
      .replaceAll(RegExp(r'[#>*_`|]+'), ' ');
  final textWords = RegExp(r'[A-Za-zÁÉÍÓÚáéíóúÑñÜü0-9]+')
      .allMatches(textOnly)
      .length;
  final wordCount = textWords + (mathCount * 3);

  final isEmptySource = wordCount < 4 && unitCount == 0 && !hasVisual;
  final hasConditional =
      units.any(
        (u) =>
            u.kind == LocalStudyUnitKind.conditional ||
            u.kind == LocalStudyUnitKind.callout,
      ) ||
      _conditionalMarkerRe.hasMatch(cleaned);

  final safeReq = requestedMax < 1 ? 1 : requestedMax;
  final int effectiveMax;
  if (isEmptySource) {
    effectiveMax = 0;
  } else if (wordCount <= 45 && unitCount <= 2) {
    effectiveMax = safeReq < 2 ? safeReq : 2;
  } else if (wordCount <= 120 && unitCount <= 4) {
    effectiveMax = safeReq < 3 ? safeReq : 3;
  } else if (wordCount <= 260 || unitCount <= 6) {
    effectiveMax = safeReq < 4 ? safeReq : 4;
  } else {
    effectiveMax = safeReq;
  }

  return FlashcardContentBudget(
    wordCount: wordCount,
    unitCount: unitCount,
    hasVisual: hasVisual,
    hasConditional: hasConditional,
    effectiveMaxCards: effectiveMax,
    isEmptySource: isEmptySource,
  );
}

/// Appends an optional plain-label support note without Markdown bold markers.
String formatSynthesisWithSupportNote(
  String coreSynthesis,
  String supportNote,
  String language,
) {
  final core = coreSynthesis.trim();
  var note = supportNote
      .trim()
      .replaceFirst(RegExp(r'^\s*>\s*'), '')
      .replaceFirst(_supportNotePrefixRe, '')
      .replaceAll('**', '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (note.isEmpty) return core;
  if (note.length > 260) {
    final prefix = note.substring(0, 260);
    final lastDot = prefix.lastIndexOf('.');
    note = lastDot >= 40
        ? prefix.substring(0, lastDot + 1).trim()
        : '${prefix.trimRight()}…';
  }
  final lowCore = core.toLowerCase();
  if (lowCore.contains('nota de apoyo:') || lowCore.contains('support note:')) {
    return core;
  }
  final label = language == 'en' ? 'Support note:' : 'Nota de apoyo:';
  if (core.isEmpty) return '$label $note';
  return '$core\n\n$label $note';
}

AtomicRubric _sanitizeGeminiRubric(dynamic rawRubric) {
  if (rawRubric is! Map<String, dynamic>) {
    return const AtomicRubric();
  }
  final rawProps = (rawRubric['propositions'] as List<dynamic>? ?? const [])
      .whereType<Map<String, dynamic>>()
      .take(3)
      .toList();
  final props = <RubricProposition>[];
  for (var i = 0; i < rawProps.length; i++) {
    final p = rawProps[i];
    final stmt = p['statement']?.toString().trim() ?? '';
    if (stmt.isEmpty) continue;
    final rawW = (p['weight'] as num?)?.toDouble() ?? 1.0;
    props.add(
      RubricProposition(
        id: p['id']?.toString().trim().isNotEmpty == true
            ? p['id'].toString().trim()
            : 'p${i + 1}',
        statement: stmt,
        required: p['required'] == null ? i == 0 : (p['required'] == true),
        weight: rawW < 0.05 ? 0.05 : rawW,
      ),
    );
  }
  final normalized = <RubricProposition>[];
  if (props.isNotEmpty) {
    final hasReq = props.any((p) => p.required);
    final totalW = props.fold<double>(0, (acc, p) => acc + p.weight);
    var running = 0.0;
    for (var i = 0; i < props.length; i++) {
      final p = props[i];
      final double w;
      if (totalW <= 0) {
        w = 1.0 / props.length;
      } else if (i == props.length - 1) {
        final rem = 1.0 - running;
        w = rem < 0 ? 0.0 : double.parse(rem.toStringAsFixed(2));
      } else {
        w = double.parse((p.weight / totalW).toStringAsFixed(2));
        running += w;
      }
      normalized.add(
        RubricProposition(
          id: p.id,
          statement: p.statement,
          required: (!hasReq && i == 0) ? true : p.required,
          weight: w,
        ),
      );
    }
  }
  return AtomicRubric(
    propositions: normalized,
    commonMisconception: rawRubric['common_misconception']?.toString().trim() ?? '',
  );
}

/// Direct Gemini BYOK (Bring Your Own Key) client for zero-server autonomous mode.
/// Allows friends on iPadOS, macOS, or Web to paste a free Gemini API key in Settings
/// and unlock OCR -> LaTeX, Structured Editorial Documents, Cognitive Lasso,
/// Socratic Evaluation, and Instant Flashcards directly with zero backend setup.
class DirectGeminiClient {
  DirectGeminiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String defaultModel = 'gemini-3.5-flash-lite';

  Uri _endpoint(String model, String apiKey) {
    final resolved = model.trim().isEmpty ? defaultModel : model.trim();
    return Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$resolved:generateContent?key=${Uri.encodeQueryComponent(apiKey.trim())}',
    );
  }

  Future<bool> testApiKey({
    required String apiKey,
    String model = defaultModel,
  }) async {
    if (apiKey.trim().isEmpty) return false;
    try {
      final raw = await _generateText(
        apiKey: apiKey,
        model: model,
        systemPrompt: 'Reply with OK.',
        parts: const [
          {'text': 'ping'},
        ],
        expectJson: false,
      );
      return raw.trim().isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<PencilRecognitionResult> recognizePencil({
    required String apiKey,
    required Uint8List pngBytes,
    String model = defaultModel,
    String contextHint = '',
  }) async {
    final json = await _generateJson(
      apiKey: apiKey,
      model: model,
      systemPrompt:
          'You transcribe handwritten mathematical and scientific expressions into clean LaTeX. '
          r'Return ONLY valid JSON: {"latex": "...", "display_latex": "$$...$$", "confidence": 0.95}.',
      parts: [
        {
          'text': contextHint.isNotEmpty
              ? 'Transcribe this handwritten STEM expression. Context: $contextHint'
              : 'Transcribe this handwritten STEM expression into clean LaTeX.',
        },
        {
          'inline_data': {
            'mime_type': 'image/png',
            'data': base64Encode(pngBytes),
          },
        },
      ],
    );
    final latex = json['latex']?.toString().trim() ?? '';
    return PencilRecognitionResult(
      latex: latex,
      displayLatex: json['display_latex']?.toString().trim().isNotEmpty == true
          ? json['display_latex']!.toString().trim()
          : (latex.isNotEmpty ? '\$\$$latex\$\$' : ''),
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.92,
    );
  }

  Future<GenerateStructuredDocResult> generateStructuredDocument({
    required String apiKey,
    required StudioNotebook notebook,
    required List<Uint8List> pagePngs,
    String? pageId,
    EditorialDocumentMode mode = EditorialDocumentMode.faithfulClean,
    String model = defaultModel,
    String language = 'es',
  }) async {
    final langLabel = language == 'en' ? 'academic English' : 'academic Spanish';
    final targetPages = pageId == null
        ? notebook.pages
        : notebook.pages.where((p) => p.id == pageId).toList();

    // Only collect explicit typed CanvasObjects on the target page(s) as optional hints.
    // NEVER feed stale structuredDocMarkdown from previous notes back into the prompt!
    final typedHintsBuf = StringBuffer();
    for (final p in targetPages) {
      for (final ob in p.objects) {
        if (ob.objectType == CanvasObjectType.latex) {
          final eq = ob.data['latex']?.toString().trim() ?? '';
          if (eq.isNotEmpty) typedHintsBuf.writeln('\$\$$eq\$\$');
        } else if (ob.objectType == CanvasObjectType.text) {
          final txt = ob.data['text']?.toString().trim() ?? '';
          if (txt.isNotEmpty) typedHintsBuf.writeln(txt);
        }
      }
    }
    final typedHints = typedHintsBuf.toString().trim();

    final modeInstructions = mode == EditorialDocumentMode.faithfulClean
        ? 'MODE: FAITHFUL CLEAN ("Fiel limpio"). '
          'Transcribe ONLY and EXACTLY what is visibly written/drawn in the provided handwritten page image(s). '
          'DO NOT invent definitions, extra explanations, background theory, or text that is not in the notes. '
          'Preserve the exact title, section order, and branching arrow hierarchies using nested Markdown lists '
          '(2 spaces per nesting level, e.g. "- Tipos\\n  - Supervisado\\n    - Regresión Lineal Simple"). '
          'Transcribe every equation faithfully into clean LaTeX (\$...\$ inline, \$\$...\$\$ display). '
          'Whenever the handwritten page contains a sketch, plot, scatter chart, axes, or arrow diagram, '
          'faithfully redraw THAT exact visual as a clean, labeled inline <svg viewBox="0 0 420 240">...</svg> block '
          'preserving the student\'s axes, points, curves, and labels.'
        : 'MODE: ENRICHED STUDY ("Estudio enriquecido"). '
          'First transcribe 100% faithfully everything written/drawn in the handwritten page image(s), preserving '
          'exact title, branching arrow hierarchies via nested Markdown lists, all LaTeX equations (\$...\$ and \$\$...\$\$), '
          'and redrawing any handwritten plot/diagram faithfully as an inline <svg viewBox="0 0 420 240">...</svg>. '
          'NEVER alter or overwrite the student\'s own phrasing. '
          'Where brief conceptual clarification or a formal definition genuinely helps study, place it in a clearly '
          'separated callout block beginning with "> **Nota de apoyo:** " so the student can immediately distinguish '
          'their original notes from AI study support.';

    final parts = <Map<String, dynamic>>[
      {
        'text':
            'Transform the attached handwritten page image(s) from "${notebook.title}" (${notebook.subjectArea}) '
            'into a crisp structured editorial document in $langLabel.\n\n'
            '$modeInstructions\n\n'
            'Formatting rules:\n'
            '- Use # for main title, ## for subsections, ### for minor headings.\n'
            '- Use nested "- " bullets (2 spaces per level) to represent branching arrows/trees.\n'
            '- Keep multi-line callouts continuous with "> " on every line and no bare stray ">" lines.\n'
            '- Never include content from unrelated notes.'
            '${typedHints.isNotEmpty ? "\n\nTyped canvas objects on target page(s):\n$typedHints" : ""}',
      },
      for (final png in pagePngs.take(6))
        {
          'inline_data': {
            'mime_type': 'image/png',
            'data': base64Encode(png),
          },
        },
    ];

    final json = await _generateJson(
      apiKey: apiKey,
      model: model,
      systemPrompt:
          'You are an editorial STEM typesetter and handwritten OCR specialist. '
          'Respect 100% of the student\'s visible handwritten content, hierarchy, equations, and plots. '
          'Never hallucinate or pull text from other topics. '
          'Return ONLY valid JSON: {"markdown": "..."}',
      parts: parts,
    );

    final md = json['markdown']?.toString().trim() ?? '';
    final finalMd = md.isNotEmpty ? md : '# ${notebook.title}\n';
    return GenerateStructuredDocResult(
      markdown: finalMd,
      latexDocument: NotebookExporter.toLatex(notebook, overrideMarkdown: finalMd),
      updatedAt: DateTime.now().toUtc().toIso8601String(),
      source: 'direct_gemini',
    );
  }

  Future<LassoAuditResult> auditProof({
    required String apiKey,
    required Uint8List pngBytes,
    String model = defaultModel,
    String latexHint = '',
    String language = 'es',
  }) async {
    final langLabel = language == 'en' ? 'English' : 'Spanish';
    final json = await _generateJson(
      apiKey: apiKey,
      model: model,
      systemPrompt:
          'You are a rigorous Socratic tutor in physics, mathematics, and CS responding in $langLabel. '
          'Inspect the handwritten derivation for missing hypotheses, sign errors, or boundary conditions. '
          'Return ONLY valid JSON: {"verdict":"sound|needs_hypothesis|sign_or_algebra_error|boundary_missing",'
          '"marginal_note":"...","socratic_question":"...","missing_hypotheses":["..."]}.',
      parts: [
        {
          'text': latexHint.isNotEmpty
              ? 'Audit this handwritten derivation crop. Hint: $latexHint'
              : 'Audit this handwritten derivation crop.',
        },
        {
          'inline_data': {
            'mime_type': 'image/png',
            'data': base64Encode(pngBytes),
          },
        },
      ],
    );
    return LassoAuditResult.fromJson(json);
  }

  Future<List<StudyCard>> generateFlashcardsFromContent({
    required String apiKey,
    required StudioNotebook notebook,
    required String corpus,
    List<Uint8List> pagePngs = const [],
    List<String> existingTitles = const [],
    List<String>? allowedArchetypes,
    Map<String, String>? bridgeCandidate,
    String? anchorPageId,
    int? anchorPageIndex,
    Map<String, double>? anchorBbox,
    int maxCards = 4,
    String model = defaultModel,
    String language = 'es',
  }) async {
    final langLabel = language == 'en' ? 'academic English' : 'academic Spanish';
    const allAllowed = {
      'oral_synthesis',
      'hypothesis_breaker',
      'visual_prediction',
      'semantic_bridge',
    };
    final validArchetypes = (allowedArchetypes ?? const ['oral_synthesis'])
        .where(allAllowed.contains)
        .toList();
    if (validArchetypes.isEmpty) validArchetypes.add('oral_synthesis');
    final archetypesEnum = validArchetypes.join('|');

    final archetypeRules = <String>[
      '- "oral_synthesis": direct recall or concise explanation of one definition, property, or formula explicitly written in the note.',
      if (validArchetypes.contains('hypothesis_breaker'))
        '- "hypothesis_breaker": test breaking ONLY a condition/hypothesis explicitly stated in the note.',
      if (validArchetypes.contains('visual_prediction'))
        '- "visual_prediction": ONLY reference the actual diagram/figure present in the note.',
      if (validArchetypes.contains('semantic_bridge') && bridgeCandidate != null)
        '- "semantic_bridge": AT MOST 1 card connecting this note ONLY to the explicitly provided BRIDGE CONCEPT below.',
    ];

    final existingHint = existingTitles.isEmpty
        ? ''
        : '\n\nALREADY-COVERED CONCEPTS (DO NOT duplicate or paraphrase; return fewer cards or [] if already covered):\n- ${existingTitles.take(40).join('\n- ')}';
    final bridgeHint =
        validArchetypes.contains('semantic_bridge') && bridgeCandidate != null
        ? '\n\nBRIDGE CONCEPT (from another notebook — use ONLY if making 1 semantic_bridge card):\n'
              '- Notebook: ${bridgeCandidate['notebookTitle'] ?? ''}\n'
              '- Title: ${bridgeCandidate['title'] ?? ''}\n'
              '- Summary: ${bridgeCandidate['summary'] ?? ''}'
        : '';

    final parts = <Map<String, dynamic>>[
      {
        'text':
            'Notebook: "${notebook.title}"${notebook.subjectArea.isNotEmpty ? ' (${notebook.subjectArea})' : ''}\n'
            'Maximum allowed cards: $maxCards\n'
            'Allowed archetypes: ${validArchetypes.join(', ')}'
            '$existingHint$bridgeHint\n\n'
            'Student note:\n$corpus',
      },
      for (final png in pagePngs.take(4))
        {
          'inline_data': {
            'mime_type': 'image/png',
            'data': base64Encode(png),
          },
        },
    ];

    final json = await _generateJson(
      apiKey: apiKey,
      model: model,
      systemPrompt:
          'You are Kandly\'s pedagogical architect. Write ALL fields strictly in $langLabel.\n'
          'NON-NEGOTIABLE GROUNDING & ATOMICITY RULES:\n'
          '1. STRICT SOURCE GROUNDING (FRONT & RUBRIC): `title`, `prompt_latex`, core `formal_synthesis_latex`, '
          'and EVERY item in `atomic_rubric.propositions` MUST come strictly from facts, symbols, definitions, '
          'and conditions explicitly written in the student\'s note. Preserve the student\'s exact notation. '
          'DO NOT invent, extrapolate, or test unmentioned theorems, equivalent matrix identities, proofs, '
          'classifications, or external examples.\n'
          '2. OPTIONAL SUPPORT NOTE (BACK ONLY): You may include an optional `support_note` string (at most 1-2 short '
          'sentences of gentle intuition or helpful context, or "" if unnecessary). Do NOT put Markdown bold (`**`), '
          'and NEVER test or reference `support_note` inside `atomic_rubric`.\n'
          '3. ATOMIC & DIRECT (1 IDEA PER CARD): Each card must test ONE focused idea answerable in 15-45 seconds. '
          '`prompt_latex` must be 1-2 short, natural sentences — NO multi-part `(1)...(2)...(3)...` or `(i)...(ii)...(iii)...` lists. '
          'Core `formal_synthesis_latex` must be 2-4 concise lines.\n'
          '4. PROPORTIONAL COUNT: Return ONLY as many cards as the note genuinely supports, up to $maxCards max '
          '(for a short 1-2 sentence note, 1-2 atomic cards is ideal; return [] if already covered). NEVER pad to hit the maximum.\n'
          '5. ALLOWED ARCHETYPES ONLY ($archetypesEnum):\n${archetypeRules.join('\n')}\n'
          '6. RUBRIC: 1 to 3 concrete propositions grounded 100% in the note; weights sum to 1.0.\n'
          'Return ONLY valid JSON: {"cards":[{"title":"...","archetype":"$archetypesEnum",'
          '"prompt_latex":"...","formal_synthesis_latex":"...","support_note":"...","glossary_terms":["..."],'
          '"atomic_rubric":{"propositions":[{"id":"p1","statement":"...","required":true,"weight":1.0}],'
          '"common_misconception":"..."}}]}',
      parts: parts,
    );

    final rawCards = (json['cards'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .take(maxCards)
        .toList();
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final validSet = validArchetypes.toSet();
    var usedBridge = false;

    final out = <StudyCard>[];
    for (final rc in rawCards) {
      final prompt = rc['prompt_latex']?.toString().trim() ?? '';
      if (prompt.isEmpty) continue;
      final title = rc['title']?.toString().trim().isNotEmpty == true
          ? rc['title'].toString().trim()
          : notebook.title;
      var archetype = rc['archetype']?.toString().trim() ?? 'oral_synthesis';
      if (!validSet.contains(archetype)) {
        archetype = 'oral_synthesis';
      }
      if (archetype == 'semantic_bridge') {
        if (bridgeCandidate != null && !usedBridge) {
          usedBridge = true;
        } else {
          archetype = 'oral_synthesis';
        }
      }
      final mergedSynth = formatSynthesisWithSupportNote(
        rc['formal_synthesis_latex']?.toString() ?? '',
        rc['support_note']?.toString() ?? '',
        language,
      );
      out.add(
        StudyCard(
          id: generateStudioUuid(),
          title: title,
          archetype: archetype,
          language: language,
          subjectArea: notebook.subjectArea,
          notebookTitle: notebook.title,
          promptLatex: prompt,
          formalSynthesisLatex: mergedSynth,
          atomicRubric: _sanitizeGeminiRubric(rc['atomic_rubric']),
          glossaryTerms: (rc['glossary_terms'] as List<dynamic>? ?? const [])
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList(),
          status: 'active',
          due: nowIso,
          stability: 1.0,
          difficulty: 5.0,
          notebookId: notebook.id,
          pageId: anchorPageId ?? notebook.pages.firstOrNull?.id,
          pageIndex: anchorPageIndex ?? 0,
          anchorBbox: anchorBbox,
        ),
      );
    }
    return out;
  }

  Future<EvaluationResult> evaluateAnswer({
    required String apiKey,
    required StudyCard card,
    required int confidenceLevel,
    required int attemptCount,
    String studentText = '',
    String scratchpadLatex = '',
    String? priorSocraticQuestion,
    String model = defaultModel,
  }) async {
    final rubricJson = jsonEncode(card.atomicRubric.toJson());
    final langLabel = card.language == 'en' ? 'English' : 'Spanish';
    final json = await _generateJson(
      apiKey: apiKey,
      model: model,
      systemPrompt:
          'You are a Socratic active-recall evaluator responding in $langLabel. '
          'Grade the student answer strictly against the atomic rubric. '
          'NEVER penalize the student for omitting optional intuition from a "Nota de apoyo:" / "Support note:" block in reference synthesis. '
          'Wrap every mathematical expression, norm, subscript/superscript, or LaTeX command in \$...\$ across feedback, proposition notes, detected_errors, and socratic_question. '
          'If attemptCount == 1 and there is a minor gap, you may return status "socratic_followup" with a short socratic_question; '
          'otherwise return status "completed" with suggested_rating (1=Again, 2=Hard, 3=Good, 4=Easy). '
          'Return ONLY valid JSON: {"status":"completed|socratic_followup",'
          '"proposition_results":[{"id":"p1","status":"covered|partial|missing","note":"..."}],'
          '"detected_errors":["..."],"feedback":"...","socratic_question":null,"suggested_rating":3}.',
      parts: [
        {
          'text':
              'Card: ${card.title}\nPrompt: ${card.promptLatex}\n'
              'Reference synthesis: ${card.formalSynthesisLatex}\n'
              'Atomic rubric: $rubricJson\n'
              'Student confidence (1-3): $confidenceLevel, Attempt: $attemptCount\n'
              'Prior Socratic question: ${priorSocraticQuestion ?? "none"}\n'
              'Student response: $studentText\nScratchpad LaTeX: $scratchpadLatex',
        },
      ],
    );

    final status = json['status']?.toString() == 'socratic_followup' && attemptCount < 2
        ? 'socratic_followup'
        : 'completed';
    final rating = ((json['suggested_rating'] as num?)?.toInt() ?? 3).clamp(1, 4);
    final hc = status == 'completed' && confidenceLevel == 3 && rating <= 2;
    final nextDays = switch (rating) {
      1 => 0,
      2 => 1,
      3 => 3,
      _ => 7,
    };
    final nextDue = DateTime.now()
        .toUtc()
        .add(rating == 1 ? const Duration(minutes: 10) : Duration(days: nextDays))
        .toIso8601String();

    final propResults = (json['proposition_results'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(PropositionResult.fromJson)
        .toList();

    return EvaluationResult(
      status: status,
      propositionResults: propResults,
      detectedErrors: (json['detected_errors'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      feedback: json['feedback']?.toString() ?? '',
      socraticQuestion: json['socratic_question']?.toString(),
      suggestedRating: rating,
      finalRating: status == 'completed' ? rating : null,
      hypercorrectionTriggered: hc,
      formalSynthesisLatex: card.formalSynthesisLatex,
      nextDue: status == 'completed' ? nextDue : null,
      reviewLogId: generateStudioUuid(),
    );
  }

  Future<LassoGraphicResult> generateSvgDiagram({
    required String apiKey,
    required String promptOrLatex,
    required String themeMode,
    String model = defaultModel,
    String language = 'es',
  }) async {
    final json = await _generateJson(
      apiKey: apiKey,
      model: model,
      systemPrompt:
          'You generate crisp, self-contained scientific vector SVG diagrams (viewBox="0 0 420 260") '
          'with legible labels, clean axes/arrows, and matching editorial colors for theme "$themeMode". '
          'Return ONLY valid JSON: {"svg_content": "<svg ...>...</svg>"}',
      parts: [
        {
          'text':
              'Generate an editorial SVG diagram in ${language == "en" ? "English" : "Spanish"} for: $promptOrLatex',
        },
      ],
    );
    final svg = json['svg_content']?.toString().trim() ?? '';
    return LassoGraphicResult(
      ok: svg.contains('<svg'),
      engine: 'svg_byok',
      svgContent: svg,
      assetUrl: '',
      sourceCode: svg,
      auditApproved: svg.contains('<svg'),
      error: svg.contains('<svg') ? null : 'No se pudo generar SVG válido.',
    );
  }

  Future<Map<String, dynamic>> _generateJson({
    required String apiKey,
    required String model,
    required String systemPrompt,
    required List<Map<String, dynamic>> parts,
  }) async {
    final text = await _generateText(
      apiKey: apiKey,
      model: model,
      systemPrompt: systemPrompt,
      parts: parts,
      expectJson: true,
    );
    return parseLlmJsonObject(text);
  }

  /// Resiliently extracts and parses a JSON object from live Gemini responses,
  /// repairing markdown fences and unescaped LaTeX backslashes (`\frac`, `\nabla`, `\alpha`, etc.).
  static Map<String, dynamic> parseLlmJsonObject(String raw) {
    final candidate = _stripCodeFences(raw);
    try {
      final decoded = jsonDecode(candidate);
      if (decoded is Map<String, dynamic>) {
        // Guard against valid-JSON control-char corruption caused by single-backslash
        // LaTeX commands like \frac (\f = 0x0C) or \begin (\b = 0x08).
        if (!_containsCorruptControlEscape(decoded)) {
          return decoded;
        }
      }
    } catch (_) {
      // Fall through to LaTeX backslash repair
    }

    final repaired = repairLatexJsonBackslashes(candidate);
    final decoded = jsonDecode(repaired);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw const FormatException('Gemini response was not a JSON object');
  }

  static bool _containsCorruptControlEscape(Object? value) {
    if (value is String) {
      return value.contains('\u0008') || value.contains('\u000C');
    }
    if (value is List) {
      return value.any(_containsCorruptControlEscape);
    }
    if (value is Map) {
      return value.values.any(_containsCorruptControlEscape);
    }
    return false;
  }

  /// Repairs unescaped single backslashes inside JSON string literals (e.g. `\frac`, `\nabla`, `\alpha`)
  /// while preserving legitimate JSON escapes (`\"`, `\\`, `\/`, `\n`, `\r`, `\t`, `\uXXXX`).
  static String repairLatexJsonBackslashes(String jsonText) {
    const validEscapes = {'"', r'\', '/', 'b', 'f', 'n', 'r', 't', 'u'};
    final out = StringBuffer();
    var inString = false;

    for (var i = 0; i < jsonText.length; i++) {
      final ch = jsonText[i];
      if (!inString) {
        if (ch == '"') inString = true;
        out.write(ch);
        continue;
      }

      if (ch == '"') {
        inString = false;
        out.write(ch);
        continue;
      }

      if (ch != r'\') {
        out.write(ch);
        continue;
      }

      if (i + 1 >= jsonText.length) {
        out.write(r'\\');
        continue;
      }

      final next = jsonText[i + 1];
      if (next == r'\' || next == '"' || next == '/') {
        out.write('\\$next');
        i += 1;
        continue;
      }

      if (next == 'u') {
        if (i + 5 < jsonText.length) {
          final hex = jsonText.substring(i + 2, i + 6);
          if (RegExp(r'^[0-9a-fA-F]{4}$').hasMatch(hex)) {
            out.write('\\u$hex');
            i += 5;
            continue;
          }
        }
        out.write(r'\\u');
        i += 1;
        continue;
      }

      if (validEscapes.contains(next)) {
        final afterNext = i + 2 < jsonText.length ? jsonText[i + 2] : '';
        final isAlphaAfter =
            afterNext.isNotEmpty && RegExp(r'^[a-zA-Z]$').hasMatch(afterNext);
        // LaTeX commands starting with b/f/n/r/t (e.g. \begin, \frac, \nabla, \rho, \theta)
        // when followed by a letter: treat \b, \f, \r, \t as LaTeX backslash, and \n when
        // matching known LaTeX prefixes (\nabla, \neq, \nu, \norm, \notin, \natural, \newline).
        if (isAlphaAfter &&
            (next == 'b' || next == 'f' || next == 'r' || next == 't')) {
          out.write('\\\\$next');
          i += 1;
          continue;
        }
        if (next == 'n' && isAlphaAfter) {
          final tail = jsonText.substring(
            i + 1,
            (i + 12).clamp(i + 1, jsonText.length),
          );
          if (RegExp(
            r'^(nabla|neq|ne\b|nu\b|norm|notin|natural|newline|neg|ni\b|not\b|nmid)',
          ).hasMatch(tail)) {
            out.write(r'\\n');
            i += 1;
            continue;
          }
        }
        out.write('\\$next');
        i += 1;
        continue;
      }

      // Any other character after '\' (e.g. \alpha, \int, \sum, \partial, \cdot, \{)
      out.write('\\\\$next');
      i += 1;
    }

    return out.toString();
  }

  Future<String> _generateText({
    required String apiKey,
    required String model,
    required String systemPrompt,
    required List<Map<String, dynamic>> parts,
    required bool expectJson,
  }) async {
    final resolvedModel = model.trim().isEmpty ? defaultModel : model.trim();
    final isGemma = resolvedModel.toLowerCase().startsWith('gemma-');

    Future<http.Response> send({required bool inlineSystem}) {
      final userParts = inlineSystem && systemPrompt.trim().isNotEmpty
          ? <Map<String, dynamic>>[
              {'text': 'System instructions:\n$systemPrompt\n'},
              ...parts,
            ]
          : parts;
      final body = <String, dynamic>{
        if (!inlineSystem)
          'system_instruction': {
            'parts': [
              {'text': systemPrompt},
            ],
          },
        'contents': [
          {'role': 'user', 'parts': userParts},
        ],
        'generationConfig': {
          'temperature': 0.2,
          if (expectJson && !inlineSystem)
            'responseMimeType': 'application/json',
        },
      };
      return _client
          .post(
            _endpoint(resolvedModel, apiKey),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 45));
    }

    var resp = await send(inlineSystem: isGemma);
    if (!isGemma && resp.statusCode == 400) {
      // Fallback for models that reject system_instruction or responseMimeType
      resp = await send(inlineSystem: true);
    }

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw StateError(
        'Gemini API error (${resp.statusCode}): ${_truncate(utf8.decode(resp.bodyBytes, allowMalformed: true))}',
      );
    }
    final decoded =
        jsonDecode(utf8.decode(resp.bodyBytes, allowMalformed: true))
            as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>? ?? const [];
    if (candidates.isEmpty) {
      throw StateError('Gemini no devolvió respuesta.');
    }
    final content =
        (candidates.first as Map<String, dynamic>)['content']
            as Map<String, dynamic>?;
    final outParts = content?['parts'] as List<dynamic>? ?? const [];
    final buf = StringBuffer();
    for (final p in outParts.whereType<Map<String, dynamic>>()) {
      final t = p['text']?.toString();
      if (t != null) buf.write(t);
    }
    return buf.toString();
  }

  static String _stripCodeFences(String raw) {
    var s = raw.trim();
    if (s.startsWith('```')) {
      final firstNewline = s.indexOf('\n');
      if (firstNewline > 0) {
        s = s.substring(firstNewline + 1);
      }
      if (s.endsWith('```')) {
        s = s.substring(0, s.length - 3);
      }
    }
    final start = s.indexOf('{');
    final end = s.lastIndexOf('}');
    if (start >= 0 && end > start) {
      return s.substring(start, end + 1);
    }
    return s.trim();
  }

  static String _truncate(String s) =>
      s.length > 220 ? '${s.substring(0, 220)}…' : s;
}
