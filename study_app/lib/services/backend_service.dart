import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import '../models/study_models.dart';
import 'local_cache.dart';

class FetchCardsResult {
  const FetchCardsResult({required this.cards, required this.isOffline});

  final List<StudyCard> cards;
  final bool isOffline;
}

abstract class StudyBackend {
  BackendConfig get config;

  Future<void> updateConfig(BackendConfig newConfig);

  Future<FetchCardsResult> fetchCards();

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

  Future<String?> overrideRating({
    required String cardId,
    required int rating,
  });

  Future<BackendConfig> signInSupabase({
    required String supabaseUrl,
    required String anonKey,
    required String email,
    required String password,
  });
}

class HybridBackendService implements StudyBackend {
  HybridBackendService({
    required LocalCache cache,
    http.Client? client,
  }) : _cache = cache,
       _client = client ?? http.Client(),
       _config = cache.loadConfig(defaultLocalBaseUrl: _detectDefaultLocalUrl());

  final LocalCache _cache;
  final http.Client _client;
  BackendConfig _config;

  static String _detectDefaultLocalUrl() {
    if (kIsWeb) {
      final origin = Uri.base.origin;
      if (origin.startsWith('http')) {
        return origin;
      }
    }
    return 'http://127.0.0.1:8765';
  }

  @override
  BackendConfig get config => _config;

  String get _resolvedLocalBase {
    final trimmed = _config.localBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isNotEmpty) return trimmed;
    return _detectDefaultLocalUrl();
  }

  String get _resolvedSupabaseBase =>
      _config.supabaseUrl.trim().replaceAll(RegExp(r'/+$'), '');

  Map<String, String> _supabaseHeaders({bool withJson = true}) {
    final token = _config.supabaseAccessToken.isNotEmpty
        ? _config.supabaseAccessToken
        : _config.supabaseAnonKey;
    return {
      'apikey': _config.supabaseAnonKey,
      'Authorization': 'Bearer $token',
      if (withJson) 'Content-Type': 'application/json',
    };
  }

  @override
  Future<void> updateConfig(BackendConfig newConfig) async {
    _config = newConfig;
    await _cache.saveConfig(newConfig);
  }

  @override
  Future<BackendConfig> signInSupabase({
    required String supabaseUrl,
    required String anonKey,
    required String email,
    required String password,
  }) async {
    final cleanUrl = supabaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final resp = await _client.post(
      Uri.parse('$cleanUrl/auth/v1/token?grant_type=password'),
      headers: {
        'apikey': anonKey,
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'email': email, 'password': password}),
    );
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('Supabase login failed (${resp.statusCode}): ${resp.body}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final token = data['access_token']?.toString() ?? '';
    if (token.isEmpty) {
      throw Exception('Supabase login succeeded without access_token.');
    }
    final updated = _config.copyWith(
      mode: BackendMode.supabaseCloud,
      supabaseUrl: cleanUrl,
      supabaseAnonKey: anonKey,
      supabaseAccessToken: token,
      supabaseUserEmail: email,
    );
    await updateConfig(updated);
    return updated;
  }

  @override
  Future<FetchCardsResult> fetchCards() async {
    try {
      List<StudyCard> cards;
      if (_config.mode == BackendMode.localMac) {
        final resp = await _client
            .get(Uri.parse('$_resolvedLocalBase/cards'))
            .timeout(const Duration(seconds: 8));
        if (resp.statusCode != 200) {
          throw Exception('HTTP ${resp.statusCode}');
        }
        final decoded = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
        final rawList = decoded['cards'] as List<dynamic>? ?? const [];
        cards = rawList
            .whereType<Map<String, dynamic>>()
            .map(StudyCard.fromJson)
            .toList();
      } else {
        if (_resolvedSupabaseBase.isEmpty || _config.supabaseAnonKey.isEmpty) {
          throw Exception('Configure Supabase URL and Anon Key first.');
        }
        final uri = Uri.parse(
          '$_resolvedSupabaseBase/rest/v1/cards'
          '?select=*,fsrs_states(*),concepts(subject_area,notebooks(title))'
          '&status=eq.active&order=created_at.desc',
        );
        final resp = await _client
            .get(uri, headers: _supabaseHeaders())
            .timeout(const Duration(seconds: 10));
        if (resp.statusCode != 200) {
          throw Exception('Supabase cards error (${resp.statusCode}): ${resp.body}');
        }
        final rawList = jsonDecode(utf8.decode(resp.bodyBytes)) as List<dynamic>;
        cards = rawList
            .whereType<Map<String, dynamic>>()
            .map(StudyCard.fromJson)
            .toList();
      }

      await _cache.saveCachedCards(cards);
      return FetchCardsResult(cards: cards, isOffline: false);
    } catch (_) {
      final cached = _cache.loadCachedCards();
      return FetchCardsResult(cards: cached, isOffline: true);
    }
  }

  @override
  Future<Uint8List?> fetchGraphicBytes(String urlOrStoragePath) async {
    final cacheKey = urlOrStoragePath.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    try {
      http.Response resp;
      if (_config.mode == BackendMode.localMac) {
        final targetUrl = urlOrStoragePath.startsWith('http')
            ? urlOrStoragePath
            : '$_resolvedLocalBase$urlOrStoragePath';
        resp = await _client
            .get(Uri.parse(targetUrl))
            .timeout(const Duration(seconds: 8));
      } else {
        final cleanPath = urlOrStoragePath.replaceFirst(RegExp(r'^/+'), '');
        final targetUrl =
            '$_resolvedSupabaseBase/storage/v1/object/authenticated/card-graphics/$cleanPath';
        resp = await _client
            .get(Uri.parse(targetUrl), headers: _supabaseHeaders(withJson: false))
            .timeout(const Duration(seconds: 10));
      }
      if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
        await _cache.saveGraphicBytes(cacheKey, resp.bodyBytes);
        return resp.bodyBytes;
      }
    } catch (_) {
      // Fallback to offline cache below
    }
    return _cache.loadGraphicBytes(cacheKey);
  }

  @override
  Future<PencilRecognitionResult> recognizePencil({
    required Uint8List pngBytes,
    String contextHint = '',
    String? cardId,
    List<Map<String, dynamic>>? strokesJson,
  }) async {
    final baseUrl = _config.mode == BackendMode.localMac
        ? _resolvedLocalBase
        : _resolvedSupabaseBase;
    final headers = _config.mode == BackendMode.localMac
        ? {'Content-Type': 'application/json'}
        : _supabaseHeaders();

    final resp = await _client
        .post(
          Uri.parse('$baseUrl/functions/v1/pencil-to-latex'),
          headers: headers,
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
      throw Exception('pencil-to-latex failed (${resp.statusCode}): ${resp.body}');
    }
    final data = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    return PencilRecognitionResult.fromJson(data);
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
    final baseUrl = _config.mode == BackendMode.localMac
        ? _resolvedLocalBase
        : _resolvedSupabaseBase;
    final headers = _config.mode == BackendMode.localMac
        ? {'Content-Type': 'application/json'}
        : _supabaseHeaders();

    final resp = await _client
        .post(
          Uri.parse('$baseUrl/functions/v1/evaluate-answer'),
          headers: headers,
          body: jsonEncode({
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
      throw Exception('evaluate-answer failed (${resp.statusCode}): ${resp.body}');
    }
    final data = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    return EvaluationResult.fromJson(data);
  }

  @override
  Future<String?> overrideRating({
    required String cardId,
    required int rating,
  }) async {
    if (_config.mode == BackendMode.localMac) {
      final resp = await _client
          .post(
            Uri.parse('$_resolvedLocalBase/cards/$cardId/rate'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'rating': rating}),
          )
          .timeout(const Duration(seconds: 15));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final data = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
        return data['next_due']?.toString();
      }
      throw Exception('Rating update failed (${resp.statusCode}): ${resp.body}');
    }
    // In Supabase Cloud, re-evaluate/override via evaluate-answer or direct update when needed
    return null;
  }
}
