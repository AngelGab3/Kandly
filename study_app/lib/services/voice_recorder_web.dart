import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'voice_recorder.dart';

class _WebVoiceRecorder implements VoiceRecorder {
  web.MediaRecorder? _recorder;
  web.MediaStream? _stream;
  final List<web.Blob> _chunks = [];
  Completer<RecordedAudio?>? _stopCompleter;
  bool _recording = false;
  String _mimeType = 'audio/webm';

  @override
  bool get isSupported => true;

  @override
  bool get isRecording => _recording;

  @override
  Future<void> start() async {
    if (_recording) return;
    _chunks.clear();

    final mediaDevices = web.window.navigator.mediaDevices;
    final stream = await mediaDevices
        .getUserMedia(web.MediaStreamConstraints(audio: true.toJS))
        .toDart;
    _stream = stream;

    final recorder = web.MediaRecorder(stream);
    _mimeType = recorder.mimeType.isNotEmpty ? recorder.mimeType : 'audio/webm';

    recorder.ondataavailable = ((web.BlobEvent event) {
      if (event.data.size > 0) {
        _chunks.add(event.data);
      }
    }).toJS;

    recorder.onstop = ((web.Event _) {
      unawaited(_finalizeRecording());
    }).toJS;

    _recorder = recorder;
    recorder.start(250);
    _recording = true;
  }

  Future<void> _finalizeRecording() async {
    try {
      final blobParts = _chunks.toJS;
      final combined = web.Blob(blobParts, web.BlobPropertyBag(type: _mimeType));
      final buf = await combined.arrayBuffer().toDart;
      final bytes = buf.toDart.asUint8List();
      _stopTracks();
      _recording = false;
      _stopCompleter?.complete(
        bytes.isEmpty ? null : RecordedAudio(bytes: bytes, mimeType: _mimeType),
      );
    } catch (e) {
      _stopTracks();
      _recording = false;
      _stopCompleter?.completeError(e);
    }
  }

  @override
  Future<RecordedAudio?> stop() async {
    final recorder = _recorder;
    if (recorder == null || !_recording) {
      return null;
    }
    _stopCompleter = Completer<RecordedAudio?>();
    recorder.stop();
    return _stopCompleter!.future;
  }

  void _stopTracks() {
    final stream = _stream;
    if (stream != null) {
      final tracks = stream.getTracks().toDart;
      for (final t in tracks) {
        t.stop();
      }
      _stream = null;
    }
    _recorder = null;
  }

  @override
  void dispose() {
    _stopTracks();
    _recording = false;
  }
}

VoiceRecorder createPlatformVoiceRecorder() => _WebVoiceRecorder();
