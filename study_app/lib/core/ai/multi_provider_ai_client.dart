import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../features/notebooks/data/notebook_exporter.dart';
import '../../features/notebooks/data/notebook_repository.dart';
import '../../features/notebooks/domain/notebook_models.dart';
import '../../features/session/domain/study_models.dart';
import 'ai_provider_config.dart';
import 'direct_gemini_client.dart';

/// Unified multi-provider AI client supporting OpenRouter (Claude, GPT-4o, Qwen2.5-VL, Llama 4),
/// Groq (Llama 4 Vision), and Google Gemini, with automatic fallback across configured keys.
class MultiProviderAiClient {
  MultiProviderAiClient({
    http.Client? client,
    DirectGeminiClient? geminiClient,
  }) : _client = client ?? http.Client(),
       _gemini = geminiClient ?? DirectGeminiClient(client: client);

  final http.Client _client;
  final DirectGeminiClient _gemini;

  Future<bool> testProvider({
    required AiProviderKind provider,
    required String apiKey,
    String model = '',
  }) async {
    final cleanKey = apiKey.trim();
    if (cleanKey.isEmpty) return false;
    final resolvedModel = model.trim().isEmpty ? provider.defaultModel : model.trim();
    if (provider == AiProviderKind.gemini) {
      return _gemini.testApiKey(apiKey: cleanKey, model: resolvedModel);
    }
    try {
      final raw = await _callOpenAiCompatibleText(
        provider: provider,
        apiKey: cleanKey,
        model: resolvedModel,
        systemPrompt: 'Reply with OK.',
        userText: 'ping',
        expectJson: false,
      );
      return raw.trim().isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<T> _runWithFallback<T>(
    AiProviderBundle bundle,
    Future<T> Function(AiProviderKind provider, String key, String model) fn,
  ) async {
    final providers = bundle.orderedConfiguredProviders;
    if (providers.isEmpty) {
      throw StateError(
        'Configura una clave API (OpenRouter, Groq o Gemini) en Ajustes para usar IA en la nube.',
      );
    }
    Object? lastErr;
    for (final provider in providers) {
      try {
        return await fn(
          provider,
          bundle.apiKeyFor(provider),
          bundle.modelFor(provider),
        );
      } catch (err) {
        lastErr = err;
      }
    }
    throw lastErr ?? StateError('Ningún proveedor IA respondió correctamente.');
  }

  Future<PencilRecognitionResult> recognizePencil({
    required AiProviderBundle bundle,
    required Uint8List pngBytes,
    String contextHint = '',
  }) {
    return _runWithFallback(bundle, (provider, key, model) async {
      if (provider == AiProviderKind.gemini) {
        return _gemini.recognizePencil(
          apiKey: key,
          model: model,
          pngBytes: pngBytes,
          contextHint: contextHint,
        );
      }
      final json = await _callOpenAiCompatibleJson(
        provider: provider,
        apiKey: key,
        model: model,
        systemPrompt:
            'You transcribe handwritten mathematical and scientific expressions into clean LaTeX. '
            r'Return ONLY valid JSON: {"latex": "...", "display_latex": "$$...$$", "confidence": 0.95}.',
        userText: contextHint.isNotEmpty
            ? 'Transcribe this handwritten STEM expression. Context: $contextHint'
            : 'Transcribe this handwritten STEM expression into clean LaTeX.',
        pngImages: [pngBytes],
      );
      final latex = json['latex']?.toString().trim() ?? '';
      return PencilRecognitionResult(
        latex: latex,
        displayLatex:
            json['display_latex']?.toString().trim().isNotEmpty == true
                ? json['display_latex']!.toString().trim()
                : (latex.isNotEmpty ? '\$\$$latex\$\$' : ''),
        confidence: (json['confidence'] as num?)?.toDouble() ?? 0.92,
      );
    });
  }

  Future<LassoAuditResult> auditProof({
    required AiProviderBundle bundle,
    required Uint8List pngBytes,
    String latexHint = '',
    String language = 'es',
  }) {
    final langLabel = language == 'en' ? 'English' : 'Spanish';
    return _runWithFallback(bundle, (provider, key, model) async {
      if (provider == AiProviderKind.gemini) {
        return _gemini.auditProof(
          apiKey: key,
          model: model,
          pngBytes: pngBytes,
          latexHint: latexHint,
          language: language,
        );
      }
      final json = await _callOpenAiCompatibleJson(
        provider: provider,
        apiKey: key,
        model: model,
        systemPrompt:
            'You are a rigorous Socratic tutor in physics, mathematics, and CS responding in $langLabel. '
            'Inspect the handwritten derivation for missing hypotheses, sign errors, or boundary conditions. '
            'Return ONLY valid JSON: {"verdict":"sound|needs_hypothesis|sign_or_algebra_error|boundary_missing",'
            '"marginal_note":"...","socratic_question":"...","missing_hypotheses":["..."]}.',
        userText: latexHint.isNotEmpty
            ? 'Audit this handwritten derivation crop. Hint: $latexHint'
            : 'Audit this handwritten derivation crop.',
        pngImages: [pngBytes],
      );
      return LassoAuditResult.fromJson(json);
    });
  }

  Future<LassoGraphicResult> generateSvgDiagram({
    required AiProviderBundle bundle,
    required String promptOrLatex,
    required String themeMode,
    String language = 'es',
  }) {
    return _runWithFallback(bundle, (provider, key, model) async {
      if (provider == AiProviderKind.gemini) {
        return _gemini.generateSvgDiagram(
          apiKey: key,
          model: model,
          promptOrLatex: promptOrLatex,
          themeMode: themeMode,
          language: language,
        );
      }
      final json = await _callOpenAiCompatibleJson(
        provider: provider,
        apiKey: key,
        model: model,
        systemPrompt:
            'You generate crisp, self-contained scientific vector SVG diagrams (viewBox="0 0 420 260") '
            'with legible labels that never overlap lines or curves, clean axes/arrows, and matching editorial colors for theme "$themeMode". '
            'Return ONLY valid JSON: {"svg_content": "<svg ...>...</svg>"}',
        userText:
            'Generate an editorial SVG diagram in ${language == "en" ? "English" : "Spanish"} for: $promptOrLatex',
      );
      final svg = json['svg_content']?.toString().trim() ?? '';
      return LassoGraphicResult(
        ok: svg.contains('<svg'),
        engine: 'svg_${provider.wire}',
        svgContent: svg,
        assetUrl: '',
        sourceCode: svg,
        auditApproved: svg.contains('<svg'),
        error: svg.contains('<svg') ? null : 'No se pudo generar SVG válido.',
      );
    });
  }

  Future<GenerateStructuredDocResult> generateStructuredDocument({
    required AiProviderBundle bundle,
    required StudioNotebook notebook,
    required List<Uint8List> pagePngs,
    String? pageId,
    EditorialDocumentMode mode = EditorialDocumentMode.faithfulClean,
    String language = 'es',
    String localHybridHints = '',
  }) {
    return _runWithFallback(bundle, (provider, key, model) async {
      if (provider == AiProviderKind.gemini && localHybridHints.isEmpty) {
        return _gemini.generateStructuredDocument(
          apiKey: key,
          model: model,
          notebook: notebook,
          pagePngs: pagePngs,
          pageId: pageId,
          mode: mode,
          language: language,
        );
      }
      final langLabel =
          language == 'en' ? 'academic English' : 'academic Spanish';
      final targetPages = pageId == null
          ? notebook.pages
          : notebook.pages.where((p) => p.id == pageId).toList();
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
            'DO NOT invent definitions or unrelated text. '
            'Preserve exact titles, sections, nested "- " lists (2 spaces per level), and clean LaTeX (\$...\$ inline, \$\$...\$\$ display). '
            'For any plot/diagram/axes, output a clean inline <svg viewBox="0 0 420 240">...</svg> with non-overlapping labels placed neatly beside curves/axes.'
          : 'MODE: ENRICHED STUDY ("Estudio enriquecido"). '
            'Transcribe 100% faithfully first, preserving titles, nested lists, LaTeX, and clean <svg viewBox="0 0 420 240">...</svg> diagrams with non-overlapping labels. '
            'Place brief helpful clarifications in separated "> **Nota de apoyo:** " callouts.';

      final prompt =
          'Transform the attached handwritten page image(s) from "${notebook.title}" '
          'into a crisp structured editorial document in $langLabel.\n\n'
          '$modeInstructions'
          '${typedHints.isNotEmpty ? "\n\nTyped canvas objects on target page(s):\n$typedHints" : ""}'
          '${localHybridHints.isNotEmpty ? "\n\nLocal geometric & OCR pre-analysis (use/refine without inventing content):\n$localHybridHints" : ""}';

      if (provider == AiProviderKind.gemini) {
        return _gemini.generateStructuredDocument(
          apiKey: key,
          model: model,
          notebook: notebook,
          pagePngs: pagePngs,
          pageId: pageId,
          mode: mode,
          language: language,
        );
      }

      final json = await _callOpenAiCompatibleJson(
        provider: provider,
        apiKey: key,
        model: model,
        systemPrompt:
            'You are an editorial typesetter and handwritten OCR specialist. '
            'Respect 100% of the student\'s visible handwritten content, hierarchy, equations, and plots. '
            'Ensure SVG text labels never overlap lines/curves. Return ONLY valid JSON: {"markdown": "..."}',
        userText: prompt,
        pngImages: pagePngs.take(6).toList(),
      );
      final md = json['markdown']?.toString().trim() ?? '';
      final finalMd = md.isNotEmpty ? md : '# ${notebook.title}\n';
      return GenerateStructuredDocResult(
        markdown: finalMd,
        latexDocument: NotebookExporter.toLatex(
          notebook,
          overrideMarkdown: finalMd,
        ),
        updatedAt: DateTime.now().toUtc().toIso8601String(),
        source: 'byok_${provider.wire}',
      );
    });
  }

  Future<List<StudyCard>> generateFlashcardsFromContent({
    required AiProviderBundle bundle,
    required StudioNotebook notebook,
    required String corpus,
    List<Uint8List> pagePngs = const [],
    List<String> existingTitles = const [],
    String? anchorPageId,
    int? anchorPageIndex,
    Map<String, double>? anchorBbox,
    int maxCards = 4,
    String language = 'es',
  }) {
    return _runWithFallback(bundle, (provider, key, model) async {
      if (provider == AiProviderKind.gemini) {
        return _gemini.generateFlashcardsFromContent(
          apiKey: key,
          model: model,
          notebook: notebook,
          corpus: corpus,
          pagePngs: pagePngs,
          existingTitles: existingTitles,
          anchorPageId: anchorPageId,
          anchorPageIndex: anchorPageIndex,
          anchorBbox: anchorBbox,
          maxCards: maxCards,
          language: language,
        );
      }
      final langLabel =
          language == 'en' ? 'academic English' : 'academic Spanish';
      final existingHint = existingTitles.isEmpty
          ? ''
          : '\n\nAlready-covered flashcard concepts (DO NOT duplicate):\n- ${existingTitles.take(40).join('\n- ')}';
      final json = await _callOpenAiCompatibleJson(
        provider: provider,
        apiKey: key,
        model: model,
        systemPrompt:
            'You are Kandly pedagogical architect. Author active-recall flashcards with atomic rubrics '
            'and clean LaTeX. Return ONLY valid JSON: {"cards":[{"title":"...","archetype":"oral_synthesis",'
            '"prompt_latex":"...","formal_synthesis_latex":"...","glossary_terms":["..."],'
            '"atomic_rubric":{"propositions":[{"id":"p1","statement":"...","required":true,"weight":0.5}],'
            '"common_misconception":"..."}}]}',
        userText:
            'Distill up to $maxCards high-rigor active-recall flashcards in $langLabel for "${notebook.title}".'
            '$existingHint\n\nStudy notes:\n$corpus',
        pngImages: pagePngs.take(4).toList(),
      );

      final rawCards = (json['cards'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .take(maxCards)
          .toList();
      final nowIso = DateTime.now().toUtc().toIso8601String();
      return [
        for (final rc in rawCards)
          StudyCard(
            id: generateStudioUuid(),
            title: rc['title']?.toString().trim().isNotEmpty == true
                ? rc['title'].toString().trim()
                : notebook.title,
            archetype: rc['archetype']?.toString() ?? 'oral_synthesis',
            language: language,
            subjectArea: notebook.subjectArea,
            notebookTitle: notebook.title,
            promptLatex: rc['prompt_latex']?.toString() ?? '',
            formalSynthesisLatex:
                rc['formal_synthesis_latex']?.toString() ?? '',
            atomicRubric: rc['atomic_rubric'] is Map<String, dynamic>
                ? AtomicRubric.fromJson(
                    rc['atomic_rubric'] as Map<String, dynamic>,
                  )
                : const AtomicRubric(),
            glossaryTerms: (rc['glossary_terms'] as List<dynamic>? ?? const [])
                .map((e) => e.toString())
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
      ];
    });
  }

  Future<EvaluationResult> evaluateAnswer({
    required AiProviderBundle bundle,
    required StudyCard card,
    required int confidenceLevel,
    required int attemptCount,
    String studentText = '',
    String scratchpadLatex = '',
    String? priorSocraticQuestion,
  }) {
    return _runWithFallback(bundle, (provider, key, model) async {
      if (provider == AiProviderKind.gemini) {
        return _gemini.evaluateAnswer(
          apiKey: key,
          model: model,
          card: card,
          confidenceLevel: confidenceLevel,
          attemptCount: attemptCount,
          studentText: studentText,
          scratchpadLatex: scratchpadLatex,
          priorSocraticQuestion: priorSocraticQuestion,
        );
      }
      final rubricJson = jsonEncode(card.atomicRubric.toJson());
      final langLabel = card.language == 'en' ? 'English' : 'Spanish';
      final json = await _callOpenAiCompatibleJson(
        provider: provider,
        apiKey: key,
        model: model,
        systemPrompt:
            'You are a Socratic active-recall evaluator responding in $langLabel. '
            'Grade the student answer against the atomic rubric. '
            'Return ONLY valid JSON: {"status":"completed|socratic_followup",'
            '"proposition_results":[{"id":"p1","status":"covered|partial|missing","note":"..."}],'
            '"detected_errors":["..."],"feedback":"...","socratic_question":null,"suggested_rating":3}.',
        userText:
            'Card: ${card.title}\nPrompt: ${card.promptLatex}\n'
            'Reference synthesis: ${card.formalSynthesisLatex}\n'
            'Atomic rubric: $rubricJson\n'
            'Student confidence (1-3): $confidenceLevel, Attempt: $attemptCount\n'
            'Prior Socratic question: ${priorSocraticQuestion ?? "none"}\n'
            'Student response: $studentText\nScratchpad LaTeX: $scratchpadLatex',
      );
      final status =
          json['status']?.toString() == 'socratic_followup' && attemptCount < 2
              ? 'socratic_followup'
              : 'completed';
      final rating = ((json['suggested_rating'] as num?)?.toInt() ?? 3).clamp(
        1,
        4,
      );
      final hc = status == 'completed' && confidenceLevel == 3 && rating <= 2;
      final nextDays = switch (rating) {
        1 => 0,
        2 => 1,
        3 => 3,
        _ => 7,
      };
      final nextDue = DateTime.now()
          .toUtc()
          .add(
            rating == 1
                ? const Duration(minutes: 10)
                : Duration(days: nextDays),
          )
          .toIso8601String();
      final propResults =
          (json['proposition_results'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map(PropositionResult.fromJson)
              .toList();
      return EvaluationResult(
        status: status,
        propositionResults: propResults,
        detectedErrors:
            (json['detected_errors'] as List<dynamic>? ?? const [])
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
    });
  }

  Future<Map<String, dynamic>> _callOpenAiCompatibleJson({
    required AiProviderKind provider,
    required String apiKey,
    required String model,
    required String systemPrompt,
    required String userText,
    List<Uint8List> pngImages = const [],
  }) async {
    final text = await _callOpenAiCompatibleText(
      provider: provider,
      apiKey: apiKey,
      model: model,
      systemPrompt: systemPrompt,
      userText: userText,
      pngImages: pngImages,
      expectJson: true,
    );
    return DirectGeminiClient.parseLlmJsonObject(text);
  }

  Future<String> _callOpenAiCompatibleText({
    required AiProviderKind provider,
    required String apiKey,
    required String model,
    required String systemPrompt,
    required String userText,
    List<Uint8List> pngImages = const [],
    bool expectJson = false,
  }) async {
    final userContent = <Map<String, dynamic>>[
      {'type': 'text', 'text': userText},
      for (final img in pngImages)
        {
          'type': 'image_url',
          'image_url': {
            'url': 'data:image/png;base64,${base64Encode(img)}',
          },
        },
    ];

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ${apiKey.trim()}',
      if (provider == AiProviderKind.openRouter) ...{
        'HTTP-Referer': 'https://kandly.app',
        'X-Title': 'Kandly',
      },
    };

    Future<http.Response> sendBody(bool withJsonFormat) {
      final body = <String, dynamic>{
        'model': model,
        'temperature': 0.2,
        'max_tokens': 4096,
        'messages': [
          {'role': 'system', 'content': systemPrompt},
          {'role': 'user', 'content': userContent},
        ],
        if (withJsonFormat) 'response_format': {'type': 'json_object'},
      };
      return _client
          .post(
            Uri.parse(provider.endpoint),
            headers: headers,
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 60));
    }

    var resp = await sendBody(expectJson);
    if (expectJson && resp.statusCode == 400) {
      // Retry cleanly if a provider/model rejects response_format
      resp = await sendBody(false);
    }

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw StateError(
        '${provider.label} HTTP ${resp.statusCode}: ${resp.body}',
      );
    }

    final decoded =
        jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>? ?? const [];
    if (choices.isEmpty) {
      throw StateError('${provider.label} devolvió respuesta vacía.');
    }
    final first = choices.first as Map<String, dynamic>;
    final msg = first['message'] as Map<String, dynamic>? ?? const {};
    final content = msg['content'];
    if (content is String) return content;
    if (content is List) {
      return content
          .whereType<Map<String, dynamic>>()
          .map((part) => part['text']?.toString() ?? '')
          .join('\n')
          .trim();
    }
    return content?.toString() ?? '';
  }
}
