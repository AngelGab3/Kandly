import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'graphic_cache_store.dart';

class WebGraphicCacheStore implements GraphicCacheStore {
  static const _cacheName = 'kandly-graphics-v1';
  final MemoryGraphicCacheStore _fallback = MemoryGraphicCacheStore();

  String _cacheUrl(String cacheKey) {
    final safe = cacheKey.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    return '${web.window.location.origin}/_kandly_graphic_cache/$safe';
  }

  Future<web.Cache?> _openCache() async {
    try {
      return await web.window.caches.open(_cacheName).toDart;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Uint8List?> read(String cacheKey) async {
    final memHit = await _fallback.read(cacheKey);
    if (memHit != null) return memHit;

    final cache = await _openCache();
    if (cache == null) return null;
    try {
      final resp = await cache.match(_cacheUrl(cacheKey).toJS).toDart;
      if (resp == null) return null;
      final buf = await resp.arrayBuffer().toDart;
      final bytes = buf.toDart.asUint8List();
      if (bytes.isNotEmpty) {
        await _fallback.write(cacheKey, bytes);
        return bytes;
      }
    } catch (_) {
      // Cache API unavailable or corrupt entry
    }
    return null;
  }

  @override
  Future<void> write(String cacheKey, Uint8List bytes) async {
    await _fallback.write(cacheKey, bytes);
    final cache = await _openCache();
    if (cache == null) return;
    try {
      final response = web.Response(bytes.toJS);
      await cache.put(_cacheUrl(cacheKey).toJS, response).toDart;
    } catch (_) {
      // Best-effort Cache Storage persistence
    }
  }

  @override
  Future<void> clear() async {
    await _fallback.clear();
    try {
      await web.window.caches.delete(_cacheName).toDart;
    } catch (_) {
      // Ignore if CacheStorage unavailable
    }
  }

  @override
  Future<int> approximateBytes() => _fallback.approximateBytes();
}

GraphicCacheStore createPlatformGraphicCacheStore() => WebGraphicCacheStore();
