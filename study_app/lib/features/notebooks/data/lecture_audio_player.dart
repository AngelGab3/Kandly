import 'dart:async';
import 'dart:typed_data';

import 'lecture_audio_player_stub.dart'
    if (dart.library.js_interop) 'lecture_audio_player_web.dart';

/// Cross-platform Lecture Audio Sync playback engine tracking exact millisecond position
/// so handwritten strokes illuminate live and tapping any equation seeks immediately.
abstract class LectureAudioPlayer {
  Stream<int> get positionMsStream;
  bool get isPlaying;
  int get currentPositionMs;
  int get durationMs;

  Future<void> loadBytes(Uint8List bytes, String mimeType, {int? durationMsHint});
  Future<void> play();
  Future<void> pause();
  Future<void> seek(int positionMs);
  void dispose();

  static LectureAudioPlayer create() => createPlatformLectureAudioPlayer();
}
