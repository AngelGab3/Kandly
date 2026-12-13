import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import '../../../core/errors/app_failure.dart';
import '../domain/study_models.dart';

/// Direct HTTP adapter for Kandly's local FastAPI studio worker.
class LocalMirrorClient {
  LocalMirrorClient({required http.Client client}) : _client = client;

  final http.Client _client;

  static String detectDefaultLocalUrl() {
    if (kIsWeb) {
      final origin = Uri.base.origin;
      if (origin.startsWith('http')) {
        return origin;
      }
    }
    return 'http://127.0.0.1:8765';
  }

  String resolveBaseUrl(BackendConfig config) {
    final trimmed = config.localBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return trimmed.isNotEmpty ? trimmed : detectDefaultLocalUrl();
  }

  Future<bool> checkHealth(BackendConfig config) async {
    try {
      final resp = await _client
          .get(Uri.parse('${resolveBaseUrl(config)}/health'))
          .timeout(const Duration(seconds: 4));
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<HomeMetrics> fetchHomeMetrics(BackendConfig config) async {
    final resp = await _client
        .get(Uri.parse('${resolveBaseUrl(config)}/metrics/home'))
        .timeout(const Duration(seconds: 8));
    if (resp.statusCode != 200) {
      throw NetworkFailure('HTTP ${resp.statusCode} al consultar métricas');
    }
    final decoded =
        jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    return HomeMetrics.fromJson(decoded);
  }

  Future<List<StudyCard>> fetchDueCards(BackendConfig config) async {
    return _fetchCardsPath(config, '/cards/due');
  }

  Future<List<StudyCard>> fetchAllCards(BackendConfig config) async {
    return _fetchCardsPath(config, '/cards');
  }

  Future<List<StudyCard>> _fetchCardsPath(
    BackendConfig config,
    String path,
  ) async {
    final resp = await _client
        .get(Uri.parse('${resolveBaseUrl(config)}$path'))
        .timeout(const Duration(seconds: 8));
    if (resp.statusCode != 200) {
      throw NetworkFailure('HTTP ${resp.statusCode} al obtener tarjetas');
    }
    final decoded =
        jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    final rawList = decoded['cards'] as List<dynamic>? ?? const [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(StudyCard.fromApiJson)
        .toList();
  }

  Future<Uint8List?> fetchGraphicBytes(
    BackendConfig config,
    String urlOrPath,
  ) async {
    final base = resolveBaseUrl(config);
    final targetUrl = urlOrPath.startsWith('http')
        ? urlOrPath
        : '$base$urlOrPath';
    final resp = await _client
        .get(Uri.parse(targetUrl))
        .timeout(const Duration(seconds: 8));
    if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
      return resp.bodyBytes;
    }
    return null;
  }

  Future<PencilRecognitionResult> recognizePencil(
    BackendConfig config, {
    required Uint8List pngBytes,
    String contextHint = '',
    String? cardId,
    List<Map<String, dynamic>>? strokesJson,
  }) async {
    final resp = await _client
        .post(
          Uri.parse('${resolveBaseUrl(config)}/functions/v1/pencil-to-latex'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'image_base64': base64Encode(pngBytes),
            'mime_type': 'image/png',
            'context_hint': contextHint,
            'card_id': ?cardId,
            'strokes_json': ?strokesJson,
          }),
        )
        .timeout(const Duration(seconds: 30));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw NetworkFailure(
        'pencil-to-latex error (${resp.statusCode}): ${resp.body}',
      );
    }
    final data =
        jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    return PencilRecognitionResult.fromJson(data);
  }

  Future<EvaluationResult> evaluateAnswer(
    BackendConfig config, {
    required String cardId,
    required int confidenceLevel,
    required int attemptCount,
    String studentText = '',
    String scratchpadLatex = '',
    Uint8List? audioBytes,
    String? audioMimeType,
    String? priorSocraticQuestion,
  }) async {
    final resp = await _client
        .post(
          Uri.parse('${resolveBaseUrl(config)}/functions/v1/evaluate-answer'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'action': 'evaluate',
            'card_id': cardId,
            'confidence_level': confidenceLevel,
            'attempt_count': attemptCount,
            'student_text': studentText,
            'scratchpad_latex': scratchpadLatex,
            'audio_base64': ?(audioBytes != null ? base64Encode(audioBytes) : null),
            'audio_mime_type': ?audioMimeType,
            'prior_socratic_question': ?priorSocraticQuestion,
          }),
        )
        .timeout(const Duration(seconds: 45));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw NetworkFailure(
        'evaluate-answer error (${resp.statusCode}): ${resp.body}',
      );
    }
    final data =
        jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    return EvaluationResult.fromJson(data);
  }

  Future<OverrideRatingResult> overrideRating(
    BackendConfig config, {
    required String cardId,
    required int rating,
    String? reviewLogId,
  }) async {
    final resp = await _client
        .post(
          Uri.parse('${resolveBaseUrl(config)}/cards/$cardId/override-rating'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'rating': rating,
            'review_log_id': ?reviewLogId,
          }),
        )
        .timeout(const Duration(seconds: 15));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw NetworkFailure(
        'override-rating error (${resp.statusCode}): ${resp.body}',
      );
    }
    final data =
        jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    return OverrideRatingResult.fromJson(data);
  }
}
