import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'voice_recorder.dart';

class _NativeVoiceRecorder implements VoiceRecorder {
  final AudioRecorder _recorder = AudioRecorder();
  bool _recording = false;
  String? _currentPath;

  @override
  bool get isSupported => true;

  @override
  bool get isRecording => _recording;

  @override
  Future<void> start() async {
    if (_recording) return;
    final hasPerm = await _recorder.hasPermission();
    if (!hasPerm) {
      throw StateError('Permiso de micrófono denegado en este dispositivo.');
    }
    final tmpDir = await getTemporaryDirectory();
    final path =
        '${tmpDir.path}/kandly_voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    _currentPath = path;
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc),
      path: path,
    );
    _recording = true;
  }

  @override
  Future<RecordedAudio?> stop() async {
    if (!_recording) return null;
    final outPath = await _recorder.stop();
    _recording = false;
    final resolved = outPath ?? _currentPath;
    if (resolved == null) return null;
    final file = File(resolved);
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return null;
    return RecordedAudio(bytes: bytes, mimeType: 'audio/mp4');
  }

  @override
  void dispose() {
    _recorder.dispose();
    _recording = false;
  }
}

VoiceRecorder createPlatformVoiceRecorder() => _NativeVoiceRecorder();
