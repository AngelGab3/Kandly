import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

/// Native pencil-on-paper friction audio controller (`AVAudioEngine` on iOS/macOS).
/// Modulates subtle filtered graphite texture gain based on live stylus velocity & pressure.
class WritingSoundEngine {
  static const MethodChannel _channel = MethodChannel(
    'com.kandly.studio/native',
  );

  static int _lastSentMs = 0;

  static Future<void> updateStroke({
    required double velocityPxPerMs,
    required double pressure,
  }) async {
    if (kIsWeb) return;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - _lastSentMs < 24) return; // ~40 Hz control rate
    _lastSentMs = nowMs;
    try {
      await _channel.invokeMethod<void>('writingSoundUpdate', {
        'active': true,
        'velocity': velocityPxPerMs.clamp(0.0, 6.0),
        'pressure': pressure.clamp(0.3, 1.8),
      });
    } on MissingPluginException {
      // Safe no-op in tests or unsupported platforms
    } on PlatformException {
      // Ignore audio hardware errors
    }
  }

  static Future<void> stop() async {
    if (kIsWeb) return;
    _lastSentMs = 0;
    try {
      await _channel.invokeMethod<void>('writingSoundStop');
    } on MissingPluginException {
      // Safe no-op
    } on PlatformException {
      // Ignore
    }
  }
}
