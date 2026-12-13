import 'dart:typed_data';

import 'voice_recorder_stub.dart'
    if (dart.library.js_interop) 'voice_recorder_web.dart'
    if (dart.library.io) 'voice_recorder_native.dart';

class RecordedAudio {
  const RecordedAudio({required this.bytes, required this.mimeType});

  final Uint8List bytes;
  final String mimeType;
}

abstract class VoiceRecorder {
  bool get isSupported;
  bool get isRecording;

  Future<void> start();
  Future<RecordedAudio?> stop();
  void dispose();

  static VoiceRecorder create() => createPlatformVoiceRecorder();
}
