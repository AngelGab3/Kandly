import 'voice_recorder.dart';

class _StubVoiceRecorder implements VoiceRecorder {
  @override
  bool get isSupported => false;

  @override
  bool get isRecording => false;

  @override
  Future<void> start() async {
    throw UnsupportedError(
      'Voice recording on this platform requires Web/Safari or a native Xcode build.',
    );
  }

  @override
  Future<RecordedAudio?> stop() async => null;

  @override
  void dispose() {}
}

VoiceRecorder createPlatformVoiceRecorder() => _StubVoiceRecorder();
