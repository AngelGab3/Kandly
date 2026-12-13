import 'dart:async';

import 'package:flutter/services.dart';

import 'lecture_audio_player.dart';

/// Native AVAudioPlayer Lecture Audio Sync player via MethodChannel('com.kandly.studio/native')
/// for macOS and iPadOS, falling back safely to a synchronized clock in headless tests.
class _NativeChannelLectureAudioPlayer implements LectureAudioPlayer {
  static const MethodChannel _channel = MethodChannel(
    'com.kandly.studio/native',
  );

  final _posController = StreamController<int>.broadcast();
  Timer? _ticker;
  bool _useNative = false;
  bool _playing = false;
  bool _disposed = false;
  int _posMs = 0;
  int _durMs = 0;

  @override
  Stream<int> get positionMsStream => _posController.stream;

  @override
  bool get isPlaying => _playing;

  @override
  int get currentPositionMs => _posMs;

  @override
  int get durationMs => _durMs;

  @override
  Future<void> loadBytes(
    Uint8List bytes,
    String mimeType, {
    int? durationMsHint,
  }) async {
    _ticker?.cancel();
    _playing = false;
    _posMs = 0;
    _durMs = durationMsHint ?? (bytes.isNotEmpty ? 60000 : 0);

    try {
      final res = await _channel.invokeMapMethod<Object?, Object?>(
        'audioLoadBytes',
        {'bytes': bytes, 'mimeType': mimeType},
      );
      _useNative = true;
      final nativeDur = (res?['durationMs'] as num?)?.toInt();
      if (nativeDur != null && nativeDur > 0) {
        _durMs = nativeDur;
      }
    } on MissingPluginException {
      _useNative = false;
    } on PlatformException {
      _useNative = false;
    }
  }

  @override
  Future<void> play() async {
    if (_disposed || _playing) return;
    if (_useNative) {
      try {
        final started = await _channel.invokeMethod<bool>('audioPlay') ?? false;
        if (!started) return;
        _playing = true;
        _ticker?.cancel();
        _ticker = Timer.periodic(const Duration(milliseconds: 50), (_) async {
          if (_disposed || !_playing) return;
          try {
            final res = await _channel.invokeMapMethod<Object?, Object?>(
              'audioPosition',
            );
            if (_disposed || res == null) return;
            final pos = (res['positionMs'] as num?)?.toInt() ?? _posMs;
            final dur = (res['durationMs'] as num?)?.toInt() ?? _durMs;
            final stillPlaying = res['isPlaying'] == true;
            _posMs = pos;
            if (dur > 0) _durMs = dur;
            if (!stillPlaying) {
              _playing = false;
              _ticker?.cancel();
            }
            if (!_posController.isClosed) {
              _posController.add(_posMs);
            }
          } catch (_) {
            _playing = false;
            _ticker?.cancel();
          }
        });
        return;
      } on MissingPluginException {
        _useNative = false;
      } on PlatformException {
        _useNative = false;
      }
    }

    if (_durMs <= 0) return;
    _playing = true;
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 50), (_) {
      _posMs += 50;
      if (_posMs >= _durMs) {
        _posMs = _durMs;
        _playing = false;
        _ticker?.cancel();
      }
      if (!_posController.isClosed) {
        _posController.add(_posMs);
      }
    });
  }

  @override
  Future<void> pause() async {
    _playing = false;
    _ticker?.cancel();
    if (_useNative) {
      try {
        await _channel.invokeMethod<bool>('audioPause');
      } catch (_) {}
    }
  }

  @override
  Future<void> seek(int positionMs) async {
    final safePos = positionMs < 0 ? 0 : positionMs;
    var clamped = _durMs > 0 ? safePos.clamp(0, _durMs) : safePos;
    if (_useNative) {
      try {
        final nativePos = await _channel.invokeMethod<int>(
          'audioSeek',
          {'positionMs': clamped},
        );
        if (nativePos != null) {
          clamped = nativePos;
        }
      } catch (_) {}
    }
    _posMs = clamped;
    if (!_posController.isClosed) {
      _posController.add(_posMs);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _playing = false;
    _ticker?.cancel();
    if (_useNative) {
      _channel.invokeMethod<bool>('audioDispose').catchError((Object _) => false);
    }
    _posController.close();
  }
}

LectureAudioPlayer createPlatformLectureAudioPlayer() =>
    _NativeChannelLectureAudioPlayer();
