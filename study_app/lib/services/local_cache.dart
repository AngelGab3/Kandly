import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/study_models.dart';

/// Cross-platform offline cache backed by SharedPreferences.
class LocalCache {
  LocalCache(this._prefs);

  static const _kConfigKey = 'mynotes_backend_config_v1';
  static const _kCardsKey = 'mynotes_cached_cards_v1';
  static const _kGraphicPrefix = 'mynotes_graphic_b64_';

  final SharedPreferences _prefs;

  static Future<LocalCache> open() async {
    final prefs = await SharedPreferences.getInstance();
    return LocalCache(prefs);
  }

  BackendConfig loadConfig({String defaultLocalBaseUrl = ''}) {
    final raw = _prefs.getString(_kConfigKey);
    if (raw == null || raw.isEmpty) {
      return BackendConfig(localBaseUrl: defaultLocalBaseUrl);
    }
    try {
      return BackendConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return BackendConfig(localBaseUrl: defaultLocalBaseUrl);
    }
  }

  Future<void> saveConfig(BackendConfig config) async {
    await _prefs.setString(_kConfigKey, jsonEncode(config.toJson()));
  }

  List<StudyCard> loadCachedCards() {
    final raw = _prefs.getString(_kCardsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(StudyCard.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveCachedCards(List<StudyCard> cards) async {
    final encoded = jsonEncode(cards.map((c) => c.toJson()).toList());
    await _prefs.setString(_kCardsKey, encoded);
  }

  Uint8List? loadGraphicBytes(String cacheKey) {
    final b64 = _prefs.getString('$_kGraphicPrefix$cacheKey');
    if (b64 == null || b64.isEmpty) return null;
    try {
      return base64Decode(b64);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveGraphicBytes(String cacheKey, Uint8List bytes) async {
    await _prefs.setString('$_kGraphicPrefix$cacheKey', base64Encode(bytes));
  }
}
