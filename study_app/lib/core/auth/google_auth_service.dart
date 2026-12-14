import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../di/providers.dart';
import '../storage/token_store.dart';

/// Pure-Dart + Apple `ASWebAuthenticationSession` Google OAuth 2.0 PKCE client.
/// Requests `openid email profile` + Google Drive AppData (`drive.appdata`) so users
/// get 1-tap Google Sign-In and private cloud sync with zero external SDK lock-in.
class GoogleAuthService {
  GoogleAuthService({
    required TokenStore tokenStore,
    http.Client? client,
  }) : _tokenStore = tokenStore,
       _client = client ?? http.Client();

  static const MethodChannel _channel = MethodChannel(
    'com.kandly.studio/native',
  );
  static const String defaultScopes =
      'openid email profile https://www.googleapis.com/auth/drive.appdata';
  static const String defaultClientIdFromEnv = String.fromEnvironment(
    'GOOGLE_OAUTH_CLIENT_ID',
    defaultValue: '',
  );

  final TokenStore _tokenStore;
  final http.Client _client;

  /// Generates a high-entropy PKCE verifier + SHA-256 S256 challenge.
  static ({String verifier, String challenge}) generatePkcePair() {
    final rng = math.Random.secure();
    final bytes = List<int>.generate(32, (_) => rng.nextInt(256));
    final verifier = base64UrlEncode(bytes).replaceAll('=', '');
    final digest = sha256.convert(ascii.encode(verifier)).bytes;
    final challenge = base64UrlEncode(digest).replaceAll('=', '');
    return (verifier: verifier, challenge: challenge);
  }

  /// Derives the reversed iOS/macOS OAuth redirect URI for a Google Client ID
  /// (e.g. `12345.apps.googleusercontent.com` -> `com.googleusercontent.apps.12345:/oauth2redirect`).
  static ({String scheme, String redirectUri}) redirectForClientId(
    String clientId,
  ) {
    final trimmed = clientId.trim();
    if (trimmed.contains('.apps.googleusercontent.com')) {
      final parts = trimmed.split('.').reversed.join('.');
      return (scheme: parts, redirectUri: '$parts:/oauth2redirect');
    }
    return (
      scheme: 'com.kandly.studio',
      redirectUri: 'com.kandly.studio:/oauth2redirect',
    );
  }

  /// Builds the Google OAuth 2.0 authorization URL using PKCE S256.
  static Uri buildAuthorizationUri({
    required String clientId,
    required String redirectUri,
    required String codeChallenge,
    required String state,
  }) {
    return Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
      'client_id': clientId,
      'redirect_uri': redirectUri,
      'response_type': 'code',
      'scope': defaultScopes,
      'code_challenge': codeChallenge,
      'code_challenge_method': 'S256',
      'access_type': 'offline',
      'prompt': 'consent',
      'state': state,
    });
  }

  Future<GoogleAuthSession> loadSavedSession() =>
      _tokenStore.readGoogleSession();

  /// Runs interactive Google Sign-In via Apple's native `ASWebAuthenticationSession`,
  /// exchanges the PKCE code for tokens, fetches profile info, and persists in Keychain.
  Future<GoogleAuthSession> signIn({required String clientId}) async {
    final cleanClientId = clientId.trim().isNotEmpty
        ? clientId.trim()
        : defaultClientIdFromEnv.trim();
    if (cleanClientId.isEmpty) {
      throw StateError(
        'Configura tu Google OAuth Client ID (iOS/macOS) en Ajustes para iniciar sesión con Google.',
      );
    }

    final pkce = generatePkcePair();
    final state = generatePkcePair().verifier.substring(0, 16);
    final redir = redirectForClientId(cleanClientId);
    final authUri = buildAuthorizationUri(
      clientId: cleanClientId,
      redirectUri: redir.redirectUri,
      codeChallenge: pkce.challenge,
      state: state,
    );

    final callbackUrlStr = await _channel.invokeMethod<String>(
      'googleOAuthAuthorize',
      {
        'authUrl': authUri.toString(),
        'callbackScheme': redir.scheme,
      },
    );
    if (callbackUrlStr == null || callbackUrlStr.isEmpty) {
      throw StateError('Inicio de sesión con Google cancelado.');
    }

    final cbUri = Uri.parse(callbackUrlStr);
    final returnedState = cbUri.queryParameters['state'];
    if (returnedState != null && returnedState != state) {
      throw StateError('Estado OAuth inválido.');
    }
    final error = cbUri.queryParameters['error'];
    if (error != null && error.isNotEmpty) {
      throw StateError('Google OAuth error: $error');
    }
    final code = cbUri.queryParameters['code'];
    if (code == null || code.isEmpty) {
      throw StateError('Google no devolvió código de autorización.');
    }

    return exchangeCodeForSession(
      clientId: cleanClientId,
      code: code,
      codeVerifier: pkce.verifier,
      redirectUri: redir.redirectUri,
    );
  }

  Future<GoogleAuthSession> exchangeCodeForSession({
    required String clientId,
    required String code,
    required String codeVerifier,
    required String redirectUri,
  }) async {
    final tokenResp = await _client
        .post(
          Uri.https('oauth2.googleapis.com', '/token'),
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: {
            'client_id': clientId,
            'code': code,
            'code_verifier': codeVerifier,
            'grant_type': 'authorization_code',
            'redirect_uri': redirectUri,
          },
        )
        .timeout(const Duration(seconds: 20));

    if (tokenResp.statusCode < 200 || tokenResp.statusCode >= 300) {
      throw StateError(
        'Error obteniendo token de Google (${tokenResp.statusCode}).',
      );
    }
    final tokenJson =
        jsonDecode(utf8.decode(tokenResp.bodyBytes)) as Map<String, dynamic>;
    final accessToken = tokenJson['access_token']?.toString() ?? '';
    final refreshToken = tokenJson['refresh_token']?.toString() ?? '';
    final expiresIn = (tokenJson['expires_in'] as num?)?.toInt() ?? 3600;
    final expiresAtMs =
        DateTime.now().millisecondsSinceEpoch + (expiresIn * 1000);

    var email = '';
    var displayName = '';
    var photoUrl = '';
    try {
      final userResp = await _client
          .get(
            Uri.https('openidconnect.googleapis.com', '/v1/userinfo'),
            headers: {'Authorization': 'Bearer $accessToken'},
          )
          .timeout(const Duration(seconds: 12));
      if (userResp.statusCode == 200) {
        final u =
            jsonDecode(utf8.decode(userResp.bodyBytes)) as Map<String, dynamic>;
        email = u['email']?.toString() ?? '';
        displayName = u['name']?.toString() ?? email;
        photoUrl = u['picture']?.toString() ?? '';
      }
    } catch (_) {}

    final session = GoogleAuthSession(
      email: email.isNotEmpty ? email : 'usuario@google.com',
      displayName: displayName.isNotEmpty ? displayName : 'Cuenta de Google',
      photoUrl: photoUrl,
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAtMs: expiresAtMs,
      clientId: clientId,
    );
    await _tokenStore.writeGoogleSession(session);
    return session;
  }

  /// Refreshes an expired access token silently using the Keychain refresh token.
  Future<GoogleAuthSession> ensureValidAccessToken(
    GoogleAuthSession current,
  ) async {
    if (!current.isSignedIn) return current;
    if (!current.isExpired) return current;
    if (current.refreshToken.isEmpty || current.clientId.isEmpty) {
      return current;
    }

    final resp = await _client
        .post(
          Uri.https('oauth2.googleapis.com', '/token'),
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: {
            'client_id': current.clientId,
            'refresh_token': current.refreshToken,
            'grant_type': 'refresh_token',
          },
        )
        .timeout(const Duration(seconds: 15));

    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      final decoded =
          jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
      final nextAccess = decoded['access_token']?.toString() ?? '';
      final expiresIn = (decoded['expires_in'] as num?)?.toInt() ?? 3600;
      if (nextAccess.isNotEmpty) {
        final refreshed = current.copyWith(
          accessToken: nextAccess,
          expiresAtMs:
              DateTime.now().millisecondsSinceEpoch + (expiresIn * 1000),
        );
        await _tokenStore.writeGoogleSession(refreshed);
        return refreshed;
      }
    }
    return current;
  }

  Future<void> signOut() async {
    await _tokenStore.clearGoogleSession();
  }
}

class GoogleAuthNotifier extends Notifier<GoogleAuthSession> {
  static const _kClientIdPrefKey = 'kandly_google_oauth_client_id_v1';
  static const _kDriveSyncEnabledKey = 'kandly_google_drive_sync_enabled_v1';

  @override
  GoogleAuthSession build() {
    Future.microtask(_hydrate);
    return const GoogleAuthSession();
  }

  Future<void> _hydrate() async {
    final saved = await ref.read(tokenStoreProvider).readGoogleSession();
    if (saved.isSignedIn) {
      state = saved;
    }
  }

  String get savedClientId {
    final prefs = ref.read(sharedPreferencesProvider);
    final stored = prefs.getString(_kClientIdPrefKey)?.trim() ?? '';
    return stored.isNotEmpty
        ? stored
        : GoogleAuthService.defaultClientIdFromEnv;
  }

  Future<void> saveClientId(String clientId) async {
    await ref
        .read(sharedPreferencesProvider)
        .setString(_kClientIdPrefKey, clientId.trim());
  }

  bool get driveSyncEnabled {
    final prefs = ref.read(sharedPreferencesProvider);
    return prefs.getBool(_kDriveSyncEnabledKey) ?? true;
  }

  Future<void> setDriveSyncEnabled(bool enabled) async {
    await ref
        .read(sharedPreferencesProvider)
        .setBool(_kDriveSyncEnabledKey, enabled);
    state = state.copyWith();
  }

  Future<GoogleAuthSession> signIn({String? clientId}) async {
    final cid = (clientId ?? savedClientId).trim();
    if (cid.isNotEmpty) {
      await saveClientId(cid);
    }
    final svc = ref.read(googleAuthServiceProvider);
    final session = await svc.signIn(clientId: cid);
    state = session;
    return session;
  }

  Future<void> signOut() async {
    await ref.read(googleAuthServiceProvider).signOut();
    state = const GoogleAuthSession();
  }
}

final googleAuthServiceProvider = Provider<GoogleAuthService>((ref) {
  final tokenStore = ref.watch(tokenStoreProvider);
  final client = http.Client();
  ref.onDispose(client.close);
  return GoogleAuthService(tokenStore: tokenStore, client: client);
});

final googleAuthProvider =
    NotifierProvider<GoogleAuthNotifier, GoogleAuthSession>(
  GoogleAuthNotifier.new,
);
