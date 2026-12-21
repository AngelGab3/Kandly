import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/ai/ai_provider_config.dart';
import '../../../core/ai/direct_gemini_client.dart';
import '../../../core/ai/multi_provider_ai_client.dart';
import '../../../core/platform/apple_vision_ocr.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/storage/graphic_cache_store.dart';
import '../../../core/storage/legacy_cache_migrator.dart';
import '../../../core/storage/token_store.dart';
import '../../notebooks/domain/local_manuscript_engine.dart';
import '../domain/backend_repository.dart';
import '../domain/study_models.dart';
import 'local_mirror_repository.dart';
import 'supabase_cloud_repository.dart';

/// Offline-first BackendRepository backed by Drift SQLite/IndexedDB,
/// GraphicCacheStore (Cache Storage / disk), TokenStore (Keychain),
/// and automatic retry queue flushing.
class OfflineFirstBackendRepository implements BackendRepository {
  OfflineFirstBackendRepository({
    required AppDatabase db,
    required GraphicCacheStore graphicStore,
    required SharedPreferences prefs,
    required TokenStore tokenStore,
    required LocalMirrorClient localClient,
    required SupabaseCloudClient supabaseClient,
    DirectGeminiClient? directGeminiClient,
    MultiProviderAiClient? multiAiClient,
    required BackendConfig initialConfig,
    void Function(BackendConfig)? onConfigChanged,
  }) : _db = db,
       _graphicStore = graphicStore,
       _prefs = prefs,
       _tokenStore = tokenStore,
       _localClient = localClient,
       _supabaseClient = supabaseClient,
       _directGemini = directGeminiClient ?? DirectGeminiClient(),
       _config = initialConfig,
       _onConfigChanged = onConfigChanged {
    _multiAi = multiAiClient ?? MultiProviderAiClient(geminiClient: _directGemini);
  }

  final AppDatabase _db;
  final GraphicCacheStore _graphicStore;
  final SharedPreferences _prefs;
  final TokenStore _tokenStore;
  final LocalMirrorClient _localClient;
  final SupabaseCloudClient _supabaseClient;
  final DirectGeminiClient _directGemini;
  late final MultiProviderAiClient _multiAi;
  final void Function(BackendConfig)? _onConfigChanged;

  Future<AiProviderBundle> _resolveAiBundle() async {
    final stored = await _tokenStore.readAiProviderConfig();
    if (_config.geminiApiKey.trim().isNotEmpty &&
        stored.geminiApiKey.trim().isEmpty) {
      return stored.copyWith(
        geminiApiKey: _config.geminiApiKey.trim(),
        geminiModel: _config.geminiModel.trim().isNotEmpty
            ? _config.geminiModel.trim()
            : stored.geminiModel,
      );
    }
    return stored;
  }

  BackendConfig _config;

  @override
  BackendConfig get config => _config;

  @override
  Future<void> updateConfig(BackendConfig newConfig) async {
    _config = newConfig;
    await _tokenStore.writeTokens(
      SupabaseTokens(
        accessToken: newConfig.supabaseAccessToken,
        refreshToken: newConfig.supabaseRefreshToken,
        expiresAtMs: newConfig.supabaseTokenExpiresAtMs,
      ),
    );
    await _tokenStore.writeGeminiApiKey(newConfig.geminiApiKey);
    await _tokenStore.writeGeminiModel(newConfig.geminiModel);
    // Do not persist sensitive bearer tokens or API keys into plaintext SharedPreferences
    final sanitized = newConfig.copyWith(
      supabaseAccessToken: '',
      supabaseRefreshToken: '',
      supabaseTokenExpiresAtMs: 0,
      geminiApiKey: '',
    );
    await _prefs.setString(
      LegacyCacheMigrator.kBackendConfigKeyV2,
      jsonEncode(sanitized.toJson()),
    );
    _onConfigChanged?.call(newConfig);
  }

  Future<void> _ensureFreshSupabaseToken() async {
    if (_config.mode != BackendMode.supabaseCloud) return;
    try {
      final refreshed = await _supabaseClient.refreshSessionIfNeeded(_config);
      if (refreshed != null) {
        await updateConfig(refreshed);
      }
    } catch (_) {
      // Allow downstream call or offline fallback to handle auth failure cleanly
    }
  }

  @override
  Future<bool> checkHealth() async {
    if (_config.mode == BackendMode.directGemini) {
      return _directGemini.testApiKey(
        apiKey: _config.geminiApiKey,
        model: _config.geminiModel,
      );
    }
    if (_config.mode == BackendMode.localMac) {
      return _localClient.checkHealth(_config);
    }
    await _ensureFreshSupabaseToken();
    return _supabaseClient.checkHealth(_config);
  }

  @override
  Future<HomeMetrics> fetchHomeMetrics() async {
    if (_config.mode == BackendMode.directGemini) {
      return _db.computeOfflineHomeMetrics();
    }
    if (_config.mode == BackendMode.localMac) {
      try {
        return await _localClient.fetchHomeMetrics(_config);
      } catch (_) {
        return _db.computeOfflineHomeMetrics();
      }
    }
    try {
      await fetchAllCards();
    } catch (_) {}
    return _db.computeOfflineHomeMetrics();
  }

  @override
  Future<FetchCardsResult> fetchDueCards() async {
    var pendingCount = 0;
    try {
      pendingCount = await _db.countPendingSyncItems();
    } catch (_) {}
    if (_config.mode == BackendMode.directGemini) {
      final localDue = await _db.loadDueCards();
      return FetchCardsResult(
        cards: localDue,
        isOffline: false,
        pendingSyncCount: pendingCount,
      );
    }
    try {
      final List<StudyCard> remoteDue;
      if (_config.mode == BackendMode.localMac) {
        remoteDue = await _localClient.fetchDueCards(_config);
        try {
          final allCards = await _localClient.fetchAllCards(_config);
          await _db.replaceCachedCards(allCards);
        } catch (_) {
          if (remoteDue.isNotEmpty) {
            try {
              await _db.replaceCachedCards(remoteDue);
            } catch (_) {}
          }
        }
      } else {
        await _ensureFreshSupabaseToken();
        final allRemote = await _supabaseClient.fetchAllCards(_config);
        try {
          await _db.replaceCachedCards(allRemote);
        } catch (_) {}
        final nowUtc = DateTime.now().toUtc();
        remoteDue = allRemote.where((c) {
          if (c.status != 'active') return false;
          if (c.due == null || c.due!.isEmpty) return true;
          final d = DateTime.tryParse(c.due!)?.toUtc();
          return d == null || !d.isAfter(nowUtc);
        }).toList();
      }
      return FetchCardsResult(
        cards: remoteDue,
        isOffline: false,
        pendingSyncCount: pendingCount,
      );
    } catch (_) {
      final offlineDue = await _db.loadDueCards();
      return FetchCardsResult(
        cards: offlineDue,
        isOffline: true,
        pendingSyncCount: pendingCount,
      );
    }
  }

  @override
  Future<FetchCardsResult> fetchAllCards() async {
    var pendingCount = 0;
    try {
      pendingCount = await _db.countPendingSyncItems();
    } catch (_) {}
    if (_config.mode == BackendMode.directGemini) {
      final localAll = await _db.loadAllCards();
      return FetchCardsResult(
        cards: localAll,
        isOffline: false,
        pendingSyncCount: pendingCount,
      );
    }
    try {
      final List<StudyCard> cards;
      if (_config.mode == BackendMode.localMac) {
        cards = await _localClient.fetchAllCards(_config);
      } else {
        await _ensureFreshSupabaseToken();
        cards = await _supabaseClient.fetchAllCards(_config);
      }
      try {
        await _db.replaceCachedCards(cards);
      } catch (_) {}
      return FetchCardsResult(
        cards: cards,
        isOffline: false,
        pendingSyncCount: pendingCount,
      );
    } catch (_) {
      final cached = await _db.loadAllCards();
      return FetchCardsResult(
        cards: cached,
        isOffline: true,
        pendingSyncCount: pendingCount,
      );
    }
  }

  @override
  Future<Uint8List?> fetchGraphicBytes(String urlOrStoragePath) async {
    if (urlOrStoragePath.startsWith('data:image/')) {
      final commaIdx = urlOrStoragePath.indexOf(',');
      if (commaIdx > 0 && urlOrStoragePath.substring(0, commaIdx).contains('base64')) {
        try {
          return base64Decode(urlOrStoragePath.substring(commaIdx + 1));
        } catch (_) {
          return null;
        }
      }
    }
    final cacheKey = urlOrStoragePath.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    try {
      Uint8List? bytes;
      if (_config.mode == BackendMode.localMac) {
        bytes = await _localClient.fetchGraphicBytes(_config, urlOrStoragePath);
      } else {
        await _ensureFreshSupabaseToken();
        bytes = await _supabaseClient.fetchGraphicBytes(_config, urlOrStoragePath);
      }
      if (bytes != null && bytes.isNotEmpty) {
        await _graphicStore.write(cacheKey, bytes);
        return bytes;
      }
    } catch (_) {
      // Fall through to cached binary
    }
    return _graphicStore.read(cacheKey);
  }

  @override
  Future<PencilRecognitionResult> recognizePencil({
    required Uint8List pngBytes,
    String contextHint = '',
    String? cardId,
    List<Map<String, dynamic>>? strokesJson,
  }) async {
    final noAi = await readLocalOnlyNoAiPref();
    if (noAi) {
      final ocr = await AppleVisionOcrService().recognizePngBytes(pngBytes);
      final rawRecognized = ocr?.text.trim() ?? '';
      final recognized = LocalManuscriptEngine.normalizeOcrText(
        rawRecognized,
        forLatexBlock: true,
      );
      return PencilRecognitionResult(
        latex: recognized,
        displayLatex: recognized.isNotEmpty ? '\$\$$recognized\$\$' : '',
        confidence: ocr?.confidence ?? 0.0,
      );
    }
    final aiBundle = await _resolveAiBundle();
    if (_config.mode == BackendMode.directGemini && aiBundle.hasAnyConfiguredKey) {
      return _multiAi.recognizePencil(
        bundle: aiBundle,
        pngBytes: pngBytes,
        contextHint: contextHint,
      );
    }
    if (_config.mode == BackendMode.localMac) {
      try {
        return await _localClient.recognizePencil(
          _config,
          pngBytes: pngBytes,
          contextHint: contextHint,
          cardId: cardId,
          strokesJson: strokesJson,
        );
      } catch (err) {
        if (aiBundle.hasAnyConfiguredKey) {
          return _multiAi.recognizePencil(
            bundle: aiBundle,
            pngBytes: pngBytes,
            contextHint: contextHint,
          );
        }
        rethrow;
      }
    }
    try {
      await _ensureFreshSupabaseToken();
      return await _supabaseClient.recognizePencil(
        _config,
        pngBytes: pngBytes,
        contextHint: contextHint,
        cardId: cardId,
        strokesJson: strokesJson,
      );
    } catch (err) {
      if (aiBundle.hasAnyConfiguredKey) {
        return _multiAi.recognizePencil(
          bundle: aiBundle,
          pngBytes: pngBytes,
          contextHint: contextHint,
        );
      }
      rethrow;
    }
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
    try {
      late EvaluationResult result;
      final noAi = await readLocalOnlyNoAiPref();
      final aiBundle = await _resolveAiBundle();
      if (noAi) {
        final cards = await _db.loadAllCards();
        final card = cards.where((c) => c.id == cardId).firstOrNull;
        final combined = '$studentText $scratchpadLatex'.trim();
        final rating = combined.isEmpty ? 2 : 3;
        final nextDue = DateTime.now()
            .toUtc()
            .add(Duration(days: rating == 2 ? 1 : 3))
            .toIso8601String();
        result = EvaluationResult(
          status: 'completed',
          propositionResults: [
            for (final prop in card?.atomicRubric.propositions ?? const [])
              PropositionResult(
                id: prop.id,
                status: combined.isNotEmpty ? 'covered' : 'partial',
                note: 'Autoevaluación local (sin IA)',
              ),
          ],
          detectedErrors: const [],
          feedback:
              'Modo 100% local (sin IA): compara tu respuesta contra la síntesis formal para confirmar el resultado.',
          suggestedRating: rating,
          finalRating: rating,
          hypercorrectionTriggered: confidenceLevel == 3 && rating <= 2,
          formalSynthesisLatex: card?.formalSynthesisLatex ?? '',
          nextDue: nextDue,
          reviewLogId: 'local_${DateTime.now().microsecondsSinceEpoch}',
        );
      } else if (_config.mode == BackendMode.directGemini &&
          aiBundle.hasAnyConfiguredKey) {
        final cards = await _db.loadAllCards();
        final card = cards.where((c) => c.id == cardId).firstOrNull;
        if (card == null) {
          throw StateError('Tarjeta no encontrada en almacenamiento local.');
        }
        result = await _multiAi.evaluateAnswer(
          bundle: aiBundle,
          card: card,
          confidenceLevel: confidenceLevel,
          attemptCount: attemptCount,
          studentText: studentText,
          scratchpadLatex: scratchpadLatex,
          priorSocraticQuestion: priorSocraticQuestion,
        );
      } else if (_config.mode == BackendMode.localMac) {
        try {
          result = await _localClient.evaluateAnswer(
            _config,
            cardId: cardId,
            confidenceLevel: confidenceLevel,
            attemptCount: attemptCount,
            studentText: studentText,
            scratchpadLatex: scratchpadLatex,
            audioBytes: audioBytes,
            audioMimeType: audioMimeType,
            priorSocraticQuestion: priorSocraticQuestion,
          );
        } catch (err) {
          if (aiBundle.hasAnyConfiguredKey) {
            final cards = await _db.loadAllCards();
            final card = cards.where((c) => c.id == cardId).firstOrNull;
            if (card != null) {
              result = await _multiAi.evaluateAnswer(
                bundle: aiBundle,
                card: card,
                confidenceLevel: confidenceLevel,
                attemptCount: attemptCount,
                studentText: studentText,
                scratchpadLatex: scratchpadLatex,
                priorSocraticQuestion: priorSocraticQuestion,
              );
            } else {
              rethrow;
            }
          } else {
            rethrow;
          }
        }
      } else {
        try {
          await _ensureFreshSupabaseToken();
          result = await _supabaseClient.evaluateAnswer(
            _config,
            cardId: cardId,
            confidenceLevel: confidenceLevel,
            attemptCount: attemptCount,
            studentText: studentText,
            scratchpadLatex: scratchpadLatex,
            audioBytes: audioBytes,
            audioMimeType: audioMimeType,
            priorSocraticQuestion: priorSocraticQuestion,
          );
        } catch (err) {
          if (aiBundle.hasAnyConfiguredKey) {
            final cards = await _db.loadAllCards();
            final card = cards.where((c) => c.id == cardId).firstOrNull;
            if (card != null) {
              result = await _multiAi.evaluateAnswer(
                bundle: aiBundle,
                card: card,
                confidenceLevel: confidenceLevel,
                attemptCount: attemptCount,
                studentText: studentText,
                scratchpadLatex: scratchpadLatex,
                priorSocraticQuestion: priorSocraticQuestion,
              );
            } else {
              rethrow;
            }
          } else {
            rethrow;
          }
        }
      }
      if (result.isCompleted) {
        await _db.recordReviewLocally(
          logId:
              result.reviewLogId ??
              'local_${DateTime.now().microsecondsSinceEpoch}',
          cardId: cardId,
          confidenceLevel: confidenceLevel,
          rating: result.finalRating ?? result.suggestedRating,
          hypercorrectionTriggered: result.hypercorrectionTriggered,
          feedback: result.feedback,
          nextDue: result.nextDue,
        );
      }
      return result;
    } catch (err) {
      // Queue offline evaluation only on final text/latex attempt so user does not lose work
      final fallbackRating = confidenceLevel == 3 ? 2 : 3;
      await _db.enqueueSyncOperation(
        operation: 'evaluate_answer',
        cardId: cardId,
        payload: {
          'card_id': cardId,
          'confidence_level': confidenceLevel,
          'attempt_count': attemptCount,
          'student_text': studentText,
          'scratchpad_latex': scratchpadLatex,
          'audio_base64': ?(audioBytes != null ? base64Encode(audioBytes) : null),
          'audio_mime_type': ?audioMimeType,
          'prior_socratic_question': ?priorSocraticQuestion,
        },
      );
      await _db.recordReviewLocally(
        logId: 'queued_${DateTime.now().microsecondsSinceEpoch}',
        cardId: cardId,
        confidenceLevel: confidenceLevel,
        rating: fallbackRating,
        hypercorrectionTriggered: false,
        feedback:
            'Evaluación encolada offline ($err). Se sincronizará automáticamente al recuperar conexión.',
      );
      return EvaluationResult(
        status: 'completed',
        feedback:
            'Sin conexión con el servidor. Tu respuesta quedó guardada en la cola offline y se evaluará al reconectar.',
        suggestedRating: fallbackRating,
        finalRating: fallbackRating,
        queuedOffline: true,
        transcriptText: studentText,
      );
    }
  }

  String _localNextDueIso(int rating) {
    final now = DateTime.now().toUtc();
    return switch (rating) {
      1 => now.add(const Duration(minutes: 10)).toIso8601String(),
      2 => now.add(const Duration(days: 1)).toIso8601String(),
      3 => now.add(const Duration(days: 3)).toIso8601String(),
      _ => now.add(const Duration(days: 7)).toIso8601String(),
    };
  }

  @override
  Future<OverrideRatingResult> overrideRating({
    required String cardId,
    required int rating,
    String? reviewLogId,
  }) async {
    final localNextDue = _localNextDueIso(rating);
    final noAi = await readLocalOnlyNoAiPref();
    if (noAi || _config.mode == BackendMode.directGemini) {
      final logId = reviewLogId ?? 'local_${DateTime.now().microsecondsSinceEpoch}';
      await _db.recordReviewLocally(
        logId: logId,
        cardId: cardId,
        confidenceLevel: 2,
        rating: rating,
        hypercorrectionTriggered: false,
        feedback: 'Autoevaluación local',
        nextDue: localNextDue,
      );
      return OverrideRatingResult(
        ok: true,
        cardId: cardId,
        reviewLogId: logId,
        rating: rating,
        nextDue: localNextDue,
        reps: 1,
      );
    }
    try {
      final OverrideRatingResult res;
      if (_config.mode == BackendMode.localMac) {
        res = await _localClient.overrideRating(
          _config,
          cardId: cardId,
          rating: rating,
          reviewLogId: reviewLogId,
        );
      } else {
        await _ensureFreshSupabaseToken();
        res = await _supabaseClient.overrideRating(
          _config,
          cardId: cardId,
          rating: rating,
          reviewLogId: reviewLogId,
        );
      }
      if (res.reviewLogId != null) {
        await _db.recordReviewLocally(
          logId: res.reviewLogId!,
          cardId: cardId,
          confidenceLevel: 2,
          rating: rating,
          hypercorrectionTriggered: res.hypercorrectionTriggered,
          feedback: '',
          nextDue: res.nextDue ?? localNextDue,
        );
      }
      return res;
    } catch (_) {
      final logId = reviewLogId ?? 'queued_${DateTime.now().microsecondsSinceEpoch}';
      await _db.enqueueSyncOperation(
        operation: 'override_rating',
        cardId: cardId,
        payload: {
          'card_id': cardId,
          'rating': rating,
          'review_log_id': ?reviewLogId,
        },
      );
      await _db.recordReviewLocally(
        logId: logId,
        cardId: cardId,
        confidenceLevel: 2,
        rating: rating,
        hypercorrectionTriggered: false,
        feedback: 'Autoevaluación guardada sin conexión',
        nextDue: localNextDue,
      );
      return OverrideRatingResult(
        ok: true,
        cardId: cardId,
        reviewLogId: reviewLogId,
        rating: rating,
        nextDue: localNextDue,
        queuedOffline: true,
      );
    }
  }

  @override
  Future<BackendConfig> signInSupabase({
    required String supabaseUrl,
    required String anonKey,
    required String email,
    required String password,
  }) async {
    final updated = await _supabaseClient.signIn(
      current: _config,
      supabaseUrl: supabaseUrl,
      anonKey: anonKey,
      email: email,
      password: password,
    );
    await updateConfig(updated);
    return updated;
  }

  @override
  Future<int> flushPendingQueue() async {
    final items = await _db.getDueSyncItems();
    var flushed = 0;
    for (final item in items) {
      try {
        final payload = jsonDecode(item.payloadJson) as Map<String, dynamic>;
        if (item.operation == 'override_rating') {
          final rating = (payload['rating'] as num).toInt();
          final reviewLogId = payload['review_log_id']?.toString();
          if (_config.mode == BackendMode.localMac) {
            await _localClient.overrideRating(
              _config,
              cardId: item.cardId,
              rating: rating,
              reviewLogId: reviewLogId,
            );
          } else {
            await _ensureFreshSupabaseToken();
            await _supabaseClient.overrideRating(
              _config,
              cardId: item.cardId,
              rating: rating,
              reviewLogId: reviewLogId,
            );
          }
        } else if (item.operation == 'evaluate_answer') {
          final audioB64 = payload['audio_base64']?.toString();
          final audioBytes = audioB64 != null && audioB64.isNotEmpty
              ? base64Decode(audioB64)
              : null;
          final conf = (payload['confidence_level'] as num?)?.toInt() ?? 2;
          final attempt = (payload['attempt_count'] as num?)?.toInt() ?? 1;
          final text = payload['student_text']?.toString() ?? '';
          final latex = payload['scratchpad_latex']?.toString() ?? '';
          final mime = payload['audio_mime_type']?.toString();
          final prior = payload['prior_socratic_question']?.toString();
          if (_config.mode == BackendMode.localMac) {
            await _localClient.evaluateAnswer(
              _config,
              cardId: item.cardId,
              confidenceLevel: conf,
              attemptCount: attempt,
              studentText: text,
              scratchpadLatex: latex,
              audioBytes: audioBytes,
              audioMimeType: mime,
              priorSocraticQuestion: prior,
            );
          } else {
            await _ensureFreshSupabaseToken();
            await _supabaseClient.evaluateAnswer(
              _config,
              cardId: item.cardId,
              confidenceLevel: conf,
              attemptCount: attempt,
              studentText: text,
              scratchpadLatex: latex,
              audioBytes: audioBytes,
              audioMimeType: mime,
              priorSocraticQuestion: prior,
            );
          }
        }
        await _db.removeSyncItem(item.id);
        flushed++;
      } catch (err) {
        await _db.scheduleSyncRetry(item.id, item.retryCount, err.toString());
      }
    }
    return flushed;
  }

  @override
  Future<int> pendingQueueCount() => _db.countPendingSyncItems();

  @override
  Future<int> deleteCards(List<String> cardIds) async {
    if (cardIds.isEmpty) return 0;
    await _db.deleteCachedCards(cardIds);
    if (_config.mode == BackendMode.localMac) {
      final base = _config.localBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
      if (base.isNotEmpty) {
        try {
          await http
              .post(
                Uri.parse('$base/cards/batch-delete'),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({'ids': cardIds}),
              )
              .timeout(const Duration(seconds: 6));
        } catch (_) {}
      }
    } else if (_config.mode == BackendMode.supabaseCloud &&
        _config.supabaseUrl.isNotEmpty &&
        _config.supabaseAnonKey.isNotEmpty) {
      try {
        await _ensureFreshSupabaseToken();
        final base = _config.supabaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
        final token = _config.supabaseAccessToken.isNotEmpty
            ? _config.supabaseAccessToken
            : _config.supabaseAnonKey;
        final idList = cardIds.map(Uri.encodeComponent).join(',');
        await http
            .delete(
              Uri.parse('$base/rest/v1/cards?id=in.($idList)'),
              headers: {
                'apikey': _config.supabaseAnonKey,
                'Authorization': 'Bearer $token',
              },
            )
            .timeout(const Duration(seconds: 8));
      } catch (_) {}
    }
    return cardIds.length;
  }
}
