import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ai/ai_provider_config.dart';

class SupabaseTokens {
  const SupabaseTokens({
    this.accessToken = '',
    this.refreshToken = '',
    this.expiresAtMs = 0,
  });

  final String accessToken;
  final String refreshToken;
  final int expiresAtMs;

  Map<String, dynamic> toJson() => {
    'access_token': accessToken,
    'refresh_token': refreshToken,
    'expires_at_ms': expiresAtMs,
  };

  factory SupabaseTokens.fromJson(Map<String, dynamic> json) => SupabaseTokens(
    accessToken: json['access_token']?.toString() ?? '',
    refreshToken: json['refresh_token']?.toString() ?? '',
    expiresAtMs: (json['expires_at_ms'] as num?)?.toInt() ?? 0,
  );
}

class GoogleAuthSession {
  const GoogleAuthSession({
    this.email = '',
    this.displayName = '',
    this.photoUrl = '',
    this.accessToken = '',
    this.refreshToken = '',
    this.expiresAtMs = 0,
    this.clientId = '',
  });

  final String email;
  final String displayName;
  final String photoUrl;
  final String accessToken;
  final String refreshToken;
  final int expiresAtMs;
  final String clientId;

  bool get isSignedIn => email.isNotEmpty && accessToken.isNotEmpty;
  bool get isExpired =>
      expiresAtMs > 0 &&
      DateTime.now().millisecondsSinceEpoch >= (expiresAtMs - 60000);

  GoogleAuthSession copyWith({
    String? email,
    String? displayName,
    String? photoUrl,
    String? accessToken,
    String? refreshToken,
    int? expiresAtMs,
    String? clientId,
  }) => GoogleAuthSession(
    email: email ?? this.email,
    displayName: displayName ?? this.displayName,
    photoUrl: photoUrl ?? this.photoUrl,
    accessToken: accessToken ?? this.accessToken,
    refreshToken: refreshToken ?? this.refreshToken,
    expiresAtMs: expiresAtMs ?? this.expiresAtMs,
    clientId: clientId ?? this.clientId,
  );

  Map<String, dynamic> toJson() => {
    'email': email,
    'display_name': displayName,
    'photo_url': photoUrl,
    'access_token': accessToken,
    'refresh_token': refreshToken,
    'expires_at_ms': expiresAtMs,
    'client_id': clientId,
  };

  factory GoogleAuthSession.fromJson(Map<String, dynamic> json) =>
      GoogleAuthSession(
        email: json['email']?.toString() ?? '',
        displayName: json['display_name']?.toString() ?? '',
        photoUrl: json['photo_url']?.toString() ?? '',
        accessToken: json['access_token']?.toString() ?? '',
        refreshToken: json['refresh_token']?.toString() ?? '',
        expiresAtMs: (json['expires_at_ms'] as num?)?.toInt() ?? 0,
        clientId: json['client_id']?.toString() ?? '',
      );
}

/// Stores Supabase, Gemini BYOK, and Google OAuth tokens in Keychain on Apple native platforms,
/// with graceful SharedPreferences fallback on Web/test harnesses.
class TokenStore {
  TokenStore({FlutterSecureStorage? secureStorage})
    : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  static const _kTokenKey = 'kandly_supabase_tokens_v2';
  static const _kGeminiKey = 'kandly_gemini_byok_key_v1';
  static const _kGeminiModelKey = 'kandly_gemini_byok_model_v1';
  static const _kOpenRouterKey = 'kandly_openrouter_byok_key_v1';
  static const _kOpenRouterModelKey = 'kandly_openrouter_byok_model_v1';
  static const _kGroqKey = 'kandly_groq_byok_key_v1';
  static const _kGroqModelKey = 'kandly_groq_byok_model_v1';
  static const _kPreferredAiProviderKey = 'kandly_ai_preferred_provider_v1';
  static const _kGoogleSessionKey = 'kandly_google_oauth_session_v1';
  final FlutterSecureStorage _secureStorage;

  Future<String> _readSecretString(String storageKey) async {
    if (!kIsWeb) {
      try {
        final raw = await _secureStorage.read(key: storageKey);
        if (raw != null && raw.trim().isNotEmpty) {
          return raw.trim();
        }
      } catch (_) {}
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      return (prefs.getString(storageKey) ?? '').trim();
    } catch (_) {
      return '';
    }
  }

  Future<void> _writeSecretString(String storageKey, String value) async {
    final clean = value.trim();
    if (!kIsWeb) {
      try {
        if (clean.isEmpty) {
          await _secureStorage.delete(key: storageKey);
        } else {
          await _secureStorage.write(key: storageKey, value: clean);
        }
        return;
      } catch (_) {}
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      if (clean.isEmpty) {
        await prefs.remove(storageKey);
      } else {
        await prefs.setString(storageKey, clean);
      }
    } catch (_) {}
  }

  Future<String> _readPrefModel(String prefKey, String fallback) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(prefKey)?.trim();
      return (saved != null && saved.isNotEmpty) ? saved : fallback;
    } catch (_) {
      return fallback;
    }
  }

  Future<void> _writePrefModel(
    String prefKey,
    String model,
    String fallback,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final clean = model.trim();
      await prefs.setString(prefKey, clean.isEmpty ? fallback : clean);
    } catch (_) {}
  }

  Future<GoogleAuthSession> readGoogleSession() async {
    if (!kIsWeb) {
      try {
        final raw = await _secureStorage.read(key: _kGoogleSessionKey);
        if (raw != null && raw.isNotEmpty) {
          return GoogleAuthSession.fromJson(
            jsonDecode(raw) as Map<String, dynamic>,
          );
        }
      } catch (_) {}
    }
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kGoogleSessionKey);
    if (raw == null || raw.isEmpty) return const GoogleAuthSession();
    try {
      return GoogleAuthSession.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const GoogleAuthSession();
    }
  }

  Future<void> writeGoogleSession(GoogleAuthSession session) async {
    final encoded = jsonEncode(session.toJson());
    if (!kIsWeb) {
      try {
        await _secureStorage.write(key: _kGoogleSessionKey, value: encoded);
        return;
      } catch (_) {}
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kGoogleSessionKey, encoded);
  }

  Future<void> clearGoogleSession() async {
    if (!kIsWeb) {
      try {
        await _secureStorage.delete(key: _kGoogleSessionKey);
      } catch (_) {}
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kGoogleSessionKey);
  }

  Future<String> readGeminiApiKey() => _readSecretString(_kGeminiKey);

  Future<void> writeGeminiApiKey(String apiKey) =>
      _writeSecretString(_kGeminiKey, apiKey);

  Future<String> readGeminiModel() =>
      _readPrefModel(_kGeminiModelKey, 'gemini-2.5-flash');

  Future<void> writeGeminiModel(String model) =>
      _writePrefModel(_kGeminiModelKey, model, 'gemini-2.5-flash');

  Future<AiProviderBundle> readAiProviderConfig() async {
    String? prefWire;
    try {
      final prefs = await SharedPreferences.getInstance();
      prefWire = prefs.getString(_kPreferredAiProviderKey);
    } catch (_) {}
    final openRouterKey = await _readSecretString(_kOpenRouterKey);
    final groqKey = await _readSecretString(_kGroqKey);
    final geminiKey = await readGeminiApiKey();

    var preferred = AiProviderKind.fromWire(prefWire);
    if ((prefWire == null || prefWire.isEmpty) &&
        openRouterKey.isEmpty &&
        groqKey.isEmpty &&
        geminiKey.isNotEmpty) {
      preferred = AiProviderKind.gemini;
    }

    return AiProviderBundle(
      preferredProvider: preferred,
      openRouterApiKey: openRouterKey,
      openRouterModel: await _readPrefModel(
        _kOpenRouterModelKey,
        AiProviderKind.openRouter.defaultModel,
      ),
      groqApiKey: groqKey,
      groqModel: await _readPrefModel(
        _kGroqModelKey,
        AiProviderKind.groq.defaultModel,
      ),
      geminiApiKey: geminiKey,
      geminiModel: await readGeminiModel(),
    );
  }

  Future<void> writeAiProviderConfig(AiProviderBundle bundle) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kPreferredAiProviderKey,
      bundle.preferredProvider.wire,
    );
    await _writeSecretString(_kOpenRouterKey, bundle.openRouterApiKey);
    await _writePrefModel(
      _kOpenRouterModelKey,
      bundle.openRouterModel,
      AiProviderKind.openRouter.defaultModel,
    );
    await _writeSecretString(_kGroqKey, bundle.groqApiKey);
    await _writePrefModel(
      _kGroqModelKey,
      bundle.groqModel,
      AiProviderKind.groq.defaultModel,
    );
    await writeGeminiApiKey(bundle.geminiApiKey);
    await writeGeminiModel(bundle.geminiModel);
  }

  Future<SupabaseTokens> readTokens() async {
    if (!kIsWeb) {
      try {
        final raw = await _secureStorage.read(key: _kTokenKey);
        if (raw != null && raw.isNotEmpty) {
          return SupabaseTokens.fromJson(
            jsonDecode(raw) as Map<String, dynamic>,
          );
        }
      } catch (_) {
        // Fallback below if running inside widget test environment
      }
    }
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kTokenKey);
    if (raw == null || raw.isEmpty) return const SupabaseTokens();
    try {
      return SupabaseTokens.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const SupabaseTokens();
    }
  }

  Future<void> writeTokens(SupabaseTokens tokens) async {
    final encoded = jsonEncode(tokens.toJson());
    if (!kIsWeb) {
      try {
        await _secureStorage.write(key: _kTokenKey, value: encoded);
        return;
      } catch (_) {
        // Fallback below in test harnesses without native channel
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTokenKey, encoded);
  }

  Future<void> clearTokens() async {
    if (!kIsWeb) {
      try {
        await _secureStorage.delete(key: _kTokenKey);
      } catch (_) {}
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kTokenKey);
  }
}
