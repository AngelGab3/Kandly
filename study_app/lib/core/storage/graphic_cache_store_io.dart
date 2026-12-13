import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'graphic_cache_store.dart';

class IoGraphicCacheStore implements GraphicCacheStore {
  final MemoryGraphicCacheStore _mem = MemoryGraphicCacheStore();

  Future<Directory?> _resolveDir() async {
    try {
      final support = await getApplicationSupportDirectory();
      final dir = Directory('${support.path}/graphics_cache');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    } catch (_) {
      return null;
    }
  }

  String _safeName(String cacheKey) =>
      cacheKey.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');

  @override
  Future<Uint8List?> read(String cacheKey) async {
    final memHit = await _mem.read(cacheKey);
    if (memHit != null) return memHit;
    final dir = await _resolveDir();
    if (dir == null) return null;
    final file = File('${dir.path}/${_safeName(cacheKey)}');
    if (await file.exists()) {
      final bytes = await file.readAsBytes();
      await _mem.write(cacheKey, bytes);
      return bytes;
    }
    return null;
  }

  @override
  Future<void> write(String cacheKey, Uint8List bytes) async {
    await _mem.write(cacheKey, bytes);
    final dir = await _resolveDir();
    if (dir == null) return;
    final file = File('${dir.path}/${_safeName(cacheKey)}');
    await file.writeAsBytes(bytes, flush: true);
  }

  @override
  Future<void> clear() async {
    await _mem.clear();
    final dir = await _resolveDir();
    if (dir != null && await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }

  @override
  Future<int> approximateBytes() async {
    final dir = await _resolveDir();
    if (dir == null || !await dir.exists()) {
      return _mem.approximateBytes();
    }
    var sum = 0;
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File) {
        sum += await entity.length();
      }
    }
    return sum;
  }
}

GraphicCacheStore createPlatformGraphicCacheStore() => IoGraphicCacheStore();
