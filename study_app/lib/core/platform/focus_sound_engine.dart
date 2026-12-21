import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

import 'focus_sound_stub.dart'
    if (dart.library.js_interop) 'focus_sound_web.dart';

/// Curated 100% offline musical chime library for Pomodoro & Focus Timer.
enum FocusChimeId {
  zenBowl('zen_bowl', 'Cuenco Zen'),
  warmMarimba('warm_marimba', 'Marimba cálida'),
  softPiano('soft_piano', 'Acorde de piano'),
  deskBell('desk_bell', 'Campana clásica'),
  softHarp('soft_harp', 'Arpa suave'),
  crystalDrop('crystal_drop', 'Gota cristalina'),
  japaneseWood('japanese_wood', 'Madera japonesa'),
  subtlePulse('subtle_pulse', 'Pulso discreto');

  const FocusChimeId(this.wire, this.label);
  final String wire;
  final String label;

  static FocusChimeId fromWire(String? raw) {
    for (final c in FocusChimeId.values) {
      if (c.wire == raw) return c;
    }
    return FocusChimeId.zenBowl;
  }
}

/// Optional subtle ambient sound bed while Pomodoro / Timer is actively counting down.
enum FocusAmbientSound {
  none('none', 'Sin fondo'),
  softTick('soft_tick', 'Tic-tac suave'),
  gentleRain('gentle_rain', 'Lluvia tenue'),
  libraryPaper('library_paper', 'Biblioteca');

  const FocusAmbientSound(this.wire, this.label);
  final String wire;
  final String label;

  static FocusAmbientSound fromWire(String? raw) {
    for (final a in FocusAmbientSound.values) {
      if (a.wire == raw) return a;
    }
    return FocusAmbientSound.none;
  }
}

class FocusSoundEngine {
  static const MethodChannel _channel = MethodChannel(
    'com.kandly.studio/native',
  );

  static Future<void> playChime(
    FocusChimeId chime, {
    double volume = 0.85,
  }) async {
    if (kIsWeb) {
      webPlayFocusChime(chime.wire, volume.clamp(0.0, 1.0));
      return;
    }
    try {
      await _channel.invokeMethod<void>('playFocusChime', {
        'chime': chime.wire,
        'volume': volume.clamp(0.0, 1.0),
      });
    } on MissingPluginException {
      // Safe no-op in tests or unsupported platforms
    } on PlatformException {
      // Ignore hardware errors
    }
  }

  static Future<void> setAmbient(
    FocusAmbientSound ambient, {
    required bool active,
    double volume = 0.35,
  }) async {
    if (kIsWeb) {
      webSetFocusAmbient(
        ambientId: ambient.wire,
        active: active,
        volume: volume.clamp(0.0, 1.0),
      );
      return;
    }
    try {
      await _channel.invokeMethod<void>('setFocusAmbient', {
        'ambient': ambient.wire,
        'active': active,
        'volume': volume.clamp(0.0, 1.0),
      });
    } on MissingPluginException {
      // Safe no-op
    } on PlatformException {
      // Ignore
    }
  }
}
