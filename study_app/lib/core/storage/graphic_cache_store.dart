import 'dart:collection';
import 'dart:typed_data';

import 'graphic_cache_store_stub.dart'
    if (dart.library.js_interop) 'graphic_cache_store_web.dart'
    if (dart.library.io) 'graphic_cache_store_io.dart';

/// Platform-appropriate binary storage for compiled SVG and PNG diagrams.
/// Never stores large binary/base64 payloads in SharedPreferences / localStorage.
abstract class GraphicCacheStore {
  Future<Uint8List?> read(String cacheKey);
  Future<void> write(String cacheKey, Uint8List bytes);
  Future<void> clear();
  Future<int> approximateBytes();

  static GraphicCacheStore create() => createPlatformGraphicCacheStore();
}

/// Bounded in-memory LRU fallback used in tests and restricted origins.
class MemoryGraphicCacheStore implements GraphicCacheStore {
  MemoryGraphicCacheStore({this.maxEntries = 128});

  final int maxEntries;
  final LinkedHashMap<String, Uint8List> _entries = LinkedHashMap();

  @override
  Future<Uint8List?> read(String cacheKey) async {
    final existing = _entries.remove(cacheKey);
    if (existing != null) {
      _entries[cacheKey] = existing;
    }
    return existing;
  }

  @override
  Future<void> write(String cacheKey, Uint8List bytes) async {
    _entries.remove(cacheKey);
    _entries[cacheKey] = bytes;
    while (_entries.length > maxEntries) {
      _entries.remove(_entries.keys.first);
    }
  }

  @override
  Future<void> clear() async {
    _entries.clear();
  }

  @override
  Future<int> approximateBytes() async {
    var total = 0;
    for (final v in _entries.values) {
      total += v.lengthInBytes;
    }
    return total;
  }
}
