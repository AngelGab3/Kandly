import 'package:shared_preferences/shared_preferences.dart';

/// Supported Gemini / Gemma 4 models selectable in Settings -> IA bajo demanda (Opcional).
const List<String> kAllowedGeminiModels = <String>[
  'gemini-3.5-flash-lite',
  'gemma-4-31b-it',
  'gemma-4-26b-a4b-it',
];

const String kDefaultGeminiModel = 'gemini-3.5-flash-lite';

/// Normalizes a saved/entered model ID to one of the 3 curated models (or preserves custom if needed).
String normalizeAllowedGeminiModel(String? raw) {
  final clean = (raw ?? '').trim();
  if (kAllowedGeminiModels.contains(clean)) {
    return clean;
  }
  return kDefaultGeminiModel;
}

/// Reads the persisted "Modo 100% local (sin IA)" preference safely even in unit test harnesses.
Future<bool> readLocalOnlyNoAiPref() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('kandly_local_only_no_ai_v1') ?? false;
  } catch (_) {
    return false;
  }
}

/// Unified Gemini-only configuration for Kandly optional cloud AI.
enum AiProviderKind {
  gemini(
    'gemini',
    'Gemini',
    'Google AI Studio con modelos ligeros de alto rendimiento.',
    'https://generativelanguage.googleapis.com/v1beta',
    kDefaultGeminiModel,
    'AIzaSy…',
    kAllowedGeminiModels,
  );

  const AiProviderKind(
    this.wire,
    this.label,
    this.description,
    this.endpoint,
    this.defaultModel,
    this.keyHint,
    this.presetModels,
  );

  final String wire;
  final String label;
  final String description;
  final String endpoint;
  final String defaultModel;
  final String keyHint;
  final List<String> presetModels;
}

class AiProviderBundle {
  const AiProviderBundle({
    this.geminiApiKey = '',
    this.geminiModel = kDefaultGeminiModel,
  });

  final AiProviderKind preferredProvider = AiProviderKind.gemini;
  final String geminiApiKey;
  final String geminiModel;

  String get effectiveModel => normalizeAllowedGeminiModel(geminiModel);
  bool get hasAnyConfiguredKey => geminiApiKey.trim().isNotEmpty;

  String apiKeyFor(AiProviderKind _) => geminiApiKey.trim();
  String modelFor(AiProviderKind _) => effectiveModel;

  AiProviderBundle copyWith({
    String? geminiApiKey,
    String? geminiModel,
  }) => AiProviderBundle(
    geminiApiKey: geminiApiKey ?? this.geminiApiKey,
    geminiModel: normalizeAllowedGeminiModel(geminiModel ?? this.geminiModel),
  );
}
