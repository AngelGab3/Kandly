import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

/// Stores Supabase auth tokens in Keychain on Apple native platforms,
/// with graceful SharedPreferences fallback on Web/test harnesses.
class TokenStore {
  TokenStore({FlutterSecureStorage? secureStorage})
    : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  static const _kTokenKey = 'kandly_supabase_tokens_v2';
  final FlutterSecureStorage _secureStorage;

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
