import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../features/notebooks/domain/notebook_models.dart';
import '../../features/session/domain/study_models.dart';
import 'ai_provider_config.dart';
import 'direct_gemini_client.dart';

/// Gemini-only AI wrapper honoring the curated model list
/// (`gemini-3.5-flash-lite`, `gemma-4-31b-it`, `gemma-4-26b-a4b-it`).
class MultiProviderAiClient {
  MultiProviderAiClient({
    http.Client? client,
    DirectGeminiClient? geminiClient,
  }) : _gemini = geminiClient ?? DirectGeminiClient(client: client);

  final DirectGeminiClient _gemini;

  Future<bool> testProvider({
    required AiProviderKind provider,
    required String apiKey,
    String model = '',
  }) async {
    final cleanKey = apiKey.trim();
    if (cleanKey.isEmpty) return false;
    return _gemini.testApiKey(
      apiKey: cleanKey,
      model: normalizeAllowedGeminiModel(model),
    );
  }

  String _requireKey(AiProviderBundle bundle) {
    final key = bundle.geminiApiKey.trim();
    if (key.isEmpty) {
      throw StateError(
        'Conecta tu Mac en Ajustes o activa el modo 100% local (sin IA).',
      );
    }
    return key;
  }

  Future<PencilRecognitionResult> recognizePencil({
    required AiProviderBundle bundle,
    required Uint8List pngBytes,
    String contextHint = '',
  }) => _gemini.recognizePencil(
    apiKey: _requireKey(bundle),
    model: bundle.effectiveModel,
    pngBytes: pngBytes,
    contextHint: contextHint,
  );

  Future<LassoAuditResult> auditProof({
    required AiProviderBundle bundle,
    required Uint8List pngBytes,
    String latexHint = '',
    String language = 'es',
  }) => _gemini.auditProof(
    apiKey: _requireKey(bundle),
    model: bundle.effectiveModel,
    pngBytes: pngBytes,
    latexHint: latexHint,
    language: language,
  );

  Future<LassoGraphicResult> generateSvgDiagram({
    required AiProviderBundle bundle,
    required String promptOrLatex,
    required String themeMode,
    String language = 'es',
  }) => _gemini.generateSvgDiagram(
    apiKey: _requireKey(bundle),
    model: bundle.effectiveModel,
    promptOrLatex: promptOrLatex,
    themeMode: themeMode,
    language: language,
  );

  Future<GenerateStructuredDocResult> generateStructuredDocument({
    required AiProviderBundle bundle,
    required StudioNotebook notebook,
    required List<Uint8List> pagePngs,
    String? pageId,
    EditorialDocumentMode mode = EditorialDocumentMode.faithfulClean,
    String language = 'es',
    String localHybridHints = '',
  }) => _gemini.generateStructuredDocument(
    apiKey: _requireKey(bundle),
    model: bundle.effectiveModel,
    notebook: notebook,
    pagePngs: pagePngs,
    pageId: pageId,
    mode: mode == EditorialDocumentMode.localOnly
        ? EditorialDocumentMode.faithfulClean
        : mode,
    language: language,
  );

  Future<List<StudyCard>> generateFlashcardsFromContent({
    required AiProviderBundle bundle,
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
    String language = 'es',
  }) => _gemini.generateFlashcardsFromContent(
    apiKey: _requireKey(bundle),
    model: bundle.effectiveModel,
    notebook: notebook,
    corpus: corpus,
    pagePngs: pagePngs,
    existingTitles: existingTitles,
    allowedArchetypes: allowedArchetypes,
    bridgeCandidate: bridgeCandidate,
    anchorPageId: anchorPageId,
    anchorPageIndex: anchorPageIndex,
    anchorBbox: anchorBbox,
    maxCards: maxCards,
    language: language,
  );

  Future<EvaluationResult> evaluateAnswer({
    required AiProviderBundle bundle,
    required StudyCard card,
    required int confidenceLevel,
    required int attemptCount,
    String studentText = '',
    String scratchpadLatex = '',
    String? priorSocraticQuestion,
  }) => _gemini.evaluateAnswer(
    apiKey: _requireKey(bundle),
    model: bundle.effectiveModel,
    card: card,
    confidenceLevel: confidenceLevel,
    attemptCount: attemptCount,
    studentText: studentText,
    scratchpadLatex: scratchpadLatex,
    priorSocraticQuestion: priorSocraticQuestion,
  );
}
