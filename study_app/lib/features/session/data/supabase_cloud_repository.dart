import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../core/errors/app_failure.dart';
import '../domain/study_models.dart';

/// Direct Supabase PostgREST + Storage + Edge Functions adapter.
/// Disambiguates PostgREST FK embeds (`concepts!cards_concept_id_fkey`) and
/// auto-refreshes expired JWTs via refresh_token.
class SupabaseCloudClient {
  SupabaseCloudClient({required http.Client client}) : _client = client;

  final http.Client _client;

  String _cleanBase(BackendConfig cfg) =>
      cfg.supabaseUrl.trim().replaceAll(RegExp(r'/+$'), '');

  Map<String, String> _headers(BackendConfig cfg, {bool withJson = true}) {
    final token = cfg.supabaseAccessToken.isNotEmpty
        ? cfg.supabaseAccessToken
        : cfg.supabaseAnonKey;
    return {
      'apikey': cfg.supabaseAnonKey,
      'Authorization': 'Bearer $token',
      if (withJson) 'Content-Type': 'application/json',
    };
  }

  Future<BackendConfig> signIn({
    required BackendConfig current,
    required String supabaseUrl,
    required String anonKey,
    required String email,
    required String password,
  }) async {
    final cleanUrl = supabaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final resp = await _client
        .post(
          Uri.parse('$cleanUrl/auth/v1/token?grant_type=password'),
          headers: {
            'apikey': anonKey,
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'email': email, 'password': password}),
        )
        .timeout(const Duration(seconds: 12));

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw AuthFailure('Supabase login failed (${resp.statusCode}): ${resp.body}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final accessToken = data['access_token']?.toString() ?? '';
    if (accessToken.isEmpty) {
      throw const AuthFailure('Supabase login did not return access_token');
    }
    final refreshToken = data['refresh_token']?.toString() ?? '';
    final expiresIn = (data['expires_in'] as num?)?.toInt() ?? 3600;
    final expiresAtMs =
        DateTime.now().toUtc().millisecondsSinceEpoch + (expiresIn * 1000);

    return current.copyWith(
      mode: BackendMode.supabaseCloud,
      supabaseUrl: cleanUrl,
      supabaseAnonKey: anonKey,
      supabaseAccessToken: accessToken,
      supabaseRefreshToken: refreshToken,
      supabaseTokenExpiresAtMs: expiresAtMs,
      supabaseUserEmail: email,
    );
  }

  Future<BackendConfig?> refreshSessionIfNeeded(BackendConfig cfg) async {
    if (!cfg.isTokenExpiringSoon() || cfg.supabaseRefreshToken.isEmpty) {
      return null;
    }
    final base = _cleanBase(cfg);
    if (base.isEmpty || cfg.supabaseAnonKey.isEmpty) return null;

    final resp = await _client
        .post(
          Uri.parse('$base/auth/v1/token?grant_type=refresh_token'),
          headers: {
            'apikey': cfg.supabaseAnonKey,
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'refresh_token': cfg.supabaseRefreshToken}),
        )
        .timeout(const Duration(seconds: 10));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw AuthFailure('Session refresh failed (${resp.statusCode})');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final accessToken = data['access_token']?.toString() ?? '';
    final refreshToken =
        data['refresh_token']?.toString() ?? cfg.supabaseRefreshToken;
    final expiresIn = (data['expires_in'] as num?)?.toInt() ?? 3600;
    final expiresAtMs =
        DateTime.now().toUtc().millisecondsSinceEpoch + (expiresIn * 1000);
    if (accessToken.isEmpty) return null;

    return cfg.copyWith(
      supabaseAccessToken: accessToken,
      supabaseRefreshToken: refreshToken,
      supabaseTokenExpiresAtMs: expiresAtMs,
    );
  }

  Future<bool> checkHealth(BackendConfig cfg) async {
    final base = _cleanBase(cfg);
    if (base.isEmpty || cfg.supabaseAnonKey.isEmpty) return false;
    try {
      final resp = await _client
          .get(
            Uri.parse('$base/rest/v1/cards?select=id&limit=1'),
            headers: _headers(cfg, withJson: false),
          )
          .timeout(const Duration(seconds: 6));
      return resp.statusCode >= 200 && resp.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Future<List<StudyCard>> fetchAllCards(BackendConfig cfg) async {
    final base = _cleanBase(cfg);
    if (base.isEmpty || cfg.supabaseAnonKey.isEmpty) {
      throw const ValidationFailure('Configura URL y Anon Key de Supabase');
    }
    // Explicitly disambiguate concept_id FK (cards also holds bridge_concept_id -> PGRST201 fix)
    // and include notebook/page anchor metadata for bidirectional "Abrir en mi cuaderno" deep-links.
    final uri = Uri.parse(
      '$base/rest/v1/cards'
      '?select=*,fsrs_states(*),'
      'concepts!cards_concept_id_fkey(subject_area,notebook_id,page_id,anchor_bbox_json,notebooks(id,title)),'
      'note_pages!cards_anchor_page_id_fkey(page_index)'
      '&order=created_at.desc',
    );
    final resp = await _client
        .get(uri, headers: _headers(cfg))
        .timeout(const Duration(seconds: 10));
    if (resp.statusCode == 401) {
      throw const AuthFailure('Sesión Supabase expirada');
    }
    if (resp.statusCode != 200) {
      throw NetworkFailure(
        'Supabase cards error (${resp.statusCode}): ${resp.body}',
      );
    }
    final rawList = jsonDecode(utf8.decode(resp.bodyBytes)) as List<dynamic>;
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(StudyCard.fromApiJson)
        .toList();
  }

  Future<List<StudyCard>> fetchDueCards(BackendConfig cfg) async {
    final all = await fetchAllCards(cfg);
    final nowUtc = DateTime.now().toUtc();
    return all.where((c) {
      if (c.status != 'active') return false;
      if (c.due == null || c.due!.isEmpty) return true;
      final parsed = DateTime.tryParse(c.due!)?.toUtc();
      return parsed == null || !parsed.isAfter(nowUtc);
    }).toList();
  }

  Future<Uint8List?> fetchGraphicBytes(
    BackendConfig cfg,
    String storagePath,
  ) async {
    final base = _cleanBase(cfg);
    final cleanPath = storagePath.replaceFirst(RegExp(r'^/+'), '');
    final uri = Uri.parse(
      '$base/storage/v1/object/authenticated/card-graphics/$cleanPath',
    );
    final resp = await _client
        .get(uri, headers: _headers(cfg, withJson: false))
        .timeout(const Duration(seconds: 10));
    if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
      return resp.bodyBytes;
    }
    return null;
  }

  Future<PencilRecognitionResult> recognizePencil(
    BackendConfig cfg, {
    required Uint8List pngBytes,
    String contextHint = '',
    String? cardId,
    List<Map<String, dynamic>>? strokesJson,
  }) async {
    final base = _cleanBase(cfg);
    final resp = await _client
        .post(
          Uri.parse('$base/functions/v1/pencil-to-latex'),
          headers: _headers(cfg),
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
    BackendConfig cfg, {
    required String cardId,
    required int confidenceLevel,
    required int attemptCount,
    String studentText = '',
    String scratchpadLatex = '',
    Uint8List? audioBytes,
    String? audioMimeType,
    String? priorSocraticQuestion,
  }) async {
    final base = _cleanBase(cfg);
    final resp = await _client
        .post(
          Uri.parse('$base/functions/v1/evaluate-answer'),
          headers: _headers(cfg),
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
    BackendConfig cfg, {
    required String cardId,
    required int rating,
    String? reviewLogId,
  }) async {
    final base = _cleanBase(cfg);
    final resp = await _client
        .post(
          Uri.parse('$base/functions/v1/evaluate-answer'),
          headers: _headers(cfg),
          body: jsonEncode({
            'action': 'override_rating',
            'card_id': cardId,
            'override_rating': rating,
            'review_log_id': ?reviewLogId,
          }),
        )
        .timeout(const Duration(seconds: 20));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw NetworkFailure(
        'override-rating Cloud error (${resp.statusCode}): ${resp.body}',
      );
    }
    final data =
        jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    return OverrideRatingResult.fromJson(data);
  }
}
