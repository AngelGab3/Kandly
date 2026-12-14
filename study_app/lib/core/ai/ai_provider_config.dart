/// Unified configuration for multi-provider BYOK vision & reasoning LLMs.
enum AiProviderKind {
  openRouter(
    'openrouter',
    'OpenRouter',
    'Una sola clave para Claude Sonnet, GPT-4o, Qwen2.5-VL y Llama 4 con gran contexto.',
    'https://openrouter.ai/api/v1/chat/completions',
    'qwen/qwen2.5-vl-72b-instruct',
    'sk-or-v1-…',
    [
      'qwen/qwen2.5-vl-72b-instruct',
      'anthropic/claude-sonnet-4',
      'openai/gpt-4o',
      'meta-llama/llama-4-maverick',
      'google/gemini-2.5-flash',
    ],
  ),
  groq(
    'groq',
    'Groq',
    'Inferencia ultrarrápida con Llama 4 Vision y amplia cuota diaria.',
    'https://api.groq.com/openai/v1/chat/completions',
    'meta-llama/llama-4-scout-17b-16e-instruct',
    'gsk_…',
    [
      'meta-llama/llama-4-scout-17b-16e-instruct',
      'meta-llama/llama-4-maverick-17b-128e-instruct',
    ],
  ),
  gemini(
    'gemini',
    'Gemini',
    'Google AI Studio (Gemini 2.5 Flash / Pro).',
    'https://generativelanguage.googleapis.com/v1beta',
    'gemini-2.5-flash',
    'AIzaSy…',
    [
      'gemini-2.5-flash',
      'gemini-2.5-pro',
    ],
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

  static AiProviderKind fromWire(String? wire) {
    final clean = (wire ?? '').trim().toLowerCase();
    for (final p in AiProviderKind.values) {
      if (p.wire == clean) return p;
    }
    return AiProviderKind.openRouter;
  }
}

class AiProviderBundle {
  const AiProviderBundle({
    this.preferredProvider = AiProviderKind.openRouter,
    this.openRouterApiKey = '',
    this.openRouterModel = 'qwen/qwen2.5-vl-72b-instruct',
    this.groqApiKey = '',
    this.groqModel = 'meta-llama/llama-4-scout-17b-16e-instruct',
    this.geminiApiKey = '',
    this.geminiModel = 'gemini-2.5-flash',
  });

  final AiProviderKind preferredProvider;
  final String openRouterApiKey;
  final String openRouterModel;
  final String groqApiKey;
  final String groqModel;
  final String geminiApiKey;
  final String geminiModel;

  String apiKeyFor(AiProviderKind kind) => switch (kind) {
    AiProviderKind.openRouter => openRouterApiKey.trim(),
    AiProviderKind.groq => groqApiKey.trim(),
    AiProviderKind.gemini => geminiApiKey.trim(),
  };

  String modelFor(AiProviderKind kind) {
    final m = switch (kind) {
      AiProviderKind.openRouter => openRouterModel.trim(),
      AiProviderKind.groq => groqModel.trim(),
      AiProviderKind.gemini => geminiModel.trim(),
    };
    return m.isEmpty ? kind.defaultModel : m;
  }

  bool get hasAnyConfiguredKey =>
      openRouterApiKey.trim().isNotEmpty ||
      groqApiKey.trim().isNotEmpty ||
      geminiApiKey.trim().isNotEmpty;

  /// Preferred provider first, followed by any other configured providers as automatic fallback.
  List<AiProviderKind> get orderedConfiguredProviders {
    final order = <AiProviderKind>[
      preferredProvider,
      for (final p in AiProviderKind.values)
        if (p != preferredProvider) p,
    ];
    return order.where((p) => apiKeyFor(p).isNotEmpty).toList();
  }

  AiProviderBundle copyWith({
    AiProviderKind? preferredProvider,
    String? openRouterApiKey,
    String? openRouterModel,
    String? groqApiKey,
    String? groqModel,
    String? geminiApiKey,
    String? geminiModel,
  }) => AiProviderBundle(
    preferredProvider: preferredProvider ?? this.preferredProvider,
    openRouterApiKey: openRouterApiKey ?? this.openRouterApiKey,
    openRouterModel: openRouterModel ?? this.openRouterModel,
    groqApiKey: groqApiKey ?? this.groqApiKey,
    groqModel: groqModel ?? this.groqModel,
    geminiApiKey: geminiApiKey ?? this.geminiApiKey,
    geminiModel: geminiModel ?? this.geminiModel,
  );
}
