import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

import '../../features/notebooks/domain/notebook_models.dart';
import 'writing_sound_stub.dart'
    if (dart.library.js_interop) 'writing_sound_web.dart';

/// Per-tool writing & tactile tool sound controller:
/// - iPadOS / iOS / macOS: native `AVAudioEngine` procedural synthesis (`.ambient`, `.mixWithOthers`)
/// - Web: low-latency Web Audio API filtered noise + clicks
class WritingSoundEngine {
  static const MethodChannel _channel = MethodChannel(
    'com.kandly.studio/native',
  );

  static int _lastSentMs = 0;

  static String toolProfileForMode(CanvasToolMode mode) => switch (mode) {
    CanvasToolMode.pencil => 'pencil',
    CanvasToolMode.technicalPen => 'technical_pen',
    CanvasToolMode.brush => 'brush',
    CanvasToolMode.highlighter => 'highlighter',
    CanvasToolMode.eraserVector || CanvasToolMode.eraserPartial => 'eraser',
    CanvasToolMode.lassoFreehand || CanvasToolMode.lassoRect => 'lasso',
    _ => 'fountain_pen',
  };

  static Future<void> updateStroke({
    String toolProfile = 'fountain_pen',
    required double velocityPxPerMs,
    required double pressure,
    double volume = 0.75,
    String paperTexture = 'cotton',
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - _lastSentMs < 24) return; // ~40 Hz control rate
    _lastSentMs = nowMs;

    if (kIsWeb) {
      webWritingSoundUpdate(
        toolProfile: toolProfile,
        velocity: velocityPxPerMs.clamp(0.0, 6.0),
        pressure: pressure.clamp(0.3, 1.8),
        volume: volume.clamp(0.0, 1.0),
        paperTexture: paperTexture,
      );
      return;
    }

    try {
      await _channel.invokeMethod<void>('writingSoundUpdate', {
        'active': true,
        'velocity': velocityPxPerMs.clamp(0.0, 6.0),
        'pressure': pressure.clamp(0.3, 1.8),
        'tool': toolProfile,
        'volume': volume.clamp(0.0, 1.0),
        'texture': paperTexture,
      });
    } on MissingPluginException {
      // Safe no-op in tests or unsupported platforms
    } on PlatformException {
      // Ignore audio hardware errors
    }
  }

  static Future<void> playToolClick({
    required String kind,
    double volume = 0.75,
  }) async {
    if (kIsWeb) {
      webWritingSoundClick(kind: kind, volume: volume.clamp(0.0, 1.0));
      return;
    }
    try {
      await _channel.invokeMethod<void>('writingSoundClick', {
        'kind': kind,
        'volume': volume.clamp(0.0, 1.0),
      });
    } on MissingPluginException {
      // Safe no-op
    } on PlatformException {
      // Ignore
    }
  }

  static Future<void> stop() async {
    _lastSentMs = 0;
    if (kIsWeb) {
      webWritingSoundStop();
      return;
    }
    try {
      await _channel.invokeMethod<void>('writingSoundStop');
    } on MissingPluginException {
      // Safe no-op
    } on PlatformException {
      // Ignore
    }
  }
}
