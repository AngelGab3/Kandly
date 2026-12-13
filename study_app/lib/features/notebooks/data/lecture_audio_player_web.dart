import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'lecture_audio_player.dart';

class _WebLectureAudioPlayer implements LectureAudioPlayer {
  final _posController = StreamController<int>.broadcast();
  web.HTMLAudioElement? _audio;
  String? _objectUrl;
  Timer? _ticker;
  bool _playing = false;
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
    _cleanupAudio();
    _durMs = durationMsHint ?? 0;
    final blob = web.Blob(
      [bytes.toJS].toJS,
      web.BlobPropertyBag(type: mimeType),
    );
    final url = web.URL.createObjectURL(blob);
    _objectUrl = url;
    final audio = web.HTMLAudioElement()..src = url;
    audio.onended = ((web.Event _) {
      _playing = false;
      _ticker?.cancel();
      _posController.add(_durMs);
    }).toJS;
    audio.onloadedmetadata = ((web.Event _) {
      final d = audio.duration;
      if (!d.isNaN && d.isFinite && d > 0) {
        _durMs = (d * 1000).round();
      }
    }).toJS;
    _audio = audio;
  }

  @override
  Future<void> play() async {
    final audio = _audio;
    if (audio == null) return;
    await audio.play().toDart;
    _playing = true;
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 50), (_) {
      final a = _audio;
      if (a == null) return;
      _posMs = (a.currentTime * 1000).round();
      _posController.add(_posMs);
    });
  }

  @override
  Future<void> pause() async {
    _audio?.pause();
    _playing = false;
    _ticker?.cancel();
  }

  @override
  Future<void> seek(int positionMs) async {
    final clamped = positionMs.clamp(0, _durMs > 0 ? _durMs : positionMs);
    _posMs = clamped;
    if (_audio != null) {
      _audio!.currentTime = clamped / 1000.0;
    }
    _posController.add(_posMs);
  }

  void _cleanupAudio() {
    _ticker?.cancel();
    _audio?.pause();
    _audio = null;
    if (_objectUrl != null) {
      web.URL.revokeObjectURL(_objectUrl!);
      _objectUrl = null;
    }
    _playing = false;
    _posMs = 0;
  }

  @override
  void dispose() {
    _cleanupAudio();
    _posController.close();
  }
}

LectureAudioPlayer createPlatformLectureAudioPlayer() =>
    _WebLectureAudioPlayer();
