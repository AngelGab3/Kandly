import 'dart:typed_data';

import 'study_models.dart';

class FetchCardsResult {
  const FetchCardsResult({
    required this.cards,
    required this.isOffline,
    this.pendingSyncCount = 0,
  });

  final List<StudyCard> cards;
  final bool isOffline;
  final int pendingSyncCount;
}

abstract class BackendRepository {
  BackendConfig get config;

  Future<void> updateConfig(BackendConfig newConfig);

  Future<bool> checkHealth();

  Future<HomeMetrics> fetchHomeMetrics();

  Future<FetchCardsResult> fetchDueCards();

  Future<FetchCardsResult> fetchAllCards();

  Future<Uint8List?> fetchGraphicBytes(String urlOrStoragePath);

  Future<PencilRecognitionResult> recognizePencil({
    required Uint8List pngBytes,
    String contextHint = '',
    String? cardId,
    List<Map<String, dynamic>>? strokesJson,
  });

  Future<EvaluationResult> evaluateAnswer({
    required String cardId,
    required int confidenceLevel,
    required int attemptCount,
    String studentText = '',
    String scratchpadLatex = '',
    Uint8List? audioBytes,
    String? audioMimeType,
    String? priorSocraticQuestion,
  });

  Future<OverrideRatingResult> overrideRating({
    required String cardId,
    required int rating,
    String? reviewLogId,
  });

  Future<BackendConfig> signInSupabase({
    required String supabaseUrl,
    required String anonKey,
    required String email,
    required String password,
  });

  Future<int> flushPendingQueue();

  Future<int> pendingQueueCount();

  Future<int> deleteCards(List<String> cardIds);
}
