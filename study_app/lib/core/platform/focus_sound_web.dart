import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

web.AudioContext? _focusCtx;
Timer? _ambientTickTimer;
web.AudioBufferSourceNode? _ambientNoiseSrc;
web.GainNode? _ambientGain;

web.AudioContext? _getFocusCtx() {
  if (_focusCtx != null) {
    if (_focusCtx!.state == 'suspended') {
      _focusCtx!.resume();
    }
    return _focusCtx;
  }
  try {
    _focusCtx = web.AudioContext();
    return _focusCtx;
  } catch (_) {
    return null;
  }
}

void _tone(
  web.AudioContext ctx, {
  required double freq,
  required double startOffset,
  required double duration,
  required double amp,
  String type = 'sine',
}) {
  final osc = ctx.createOscillator();
  final gain = ctx.createGain();
  final t0 = ctx.currentTime + startOffset;
  osc.type = type;
  osc.frequency.setValueAtTime(freq, t0);
  gain.gain.setValueAtTime(0.0001, t0);
  gain.gain.linearRampToValueAtTime(amp, t0 + 0.014);
  gain.gain.exponentialRampToValueAtTime(0.0001, t0 + duration);
  osc.connect(gain);
  gain.connect(ctx.destination);
  osc.start(t0);
  osc.stop(t0 + duration + 0.02);
}

void webPlayFocusChime(String chimeId, double volume) {
  final ctx = _getFocusCtx();
  if (ctx == null) return;
  final v = (volume.clamp(0.05, 1.0)) * 0.28;
  try {
    switch (chimeId) {
      case 'zen_bowl':
        _tone(ctx, freq: 293.66, startOffset: 0.0, duration: 2.2, amp: v);
        _tone(ctx, freq: 587.33, startOffset: 0.0, duration: 1.5, amp: v * 0.35);
        _tone(ctx, freq: 880.0, startOffset: 0.0, duration: 1.1, amp: v * 0.14);
      case 'warm_marimba':
        _tone(ctx, freq: 523.25, startOffset: 0.0, duration: 0.45, amp: v, type: 'triangle');
        _tone(ctx, freq: 659.25, startOffset: 0.12, duration: 0.55, amp: v * 0.9, type: 'triangle');
        _tone(ctx, freq: 783.99, startOffset: 0.24, duration: 0.75, amp: v * 0.85, type: 'triangle');
      case 'soft_piano':
        _tone(ctx, freq: 261.63, startOffset: 0.0, duration: 1.8, amp: v * 0.65);
        _tone(ctx, freq: 329.63, startOffset: 0.04, duration: 1.7, amp: v * 0.55);
        _tone(ctx, freq: 392.00, startOffset: 0.08, duration: 1.6, amp: v * 0.5);
        _tone(ctx, freq: 493.88, startOffset: 0.12, duration: 1.5, amp: v * 0.35);
      case 'desk_bell':
        _tone(ctx, freq: 1046.5, startOffset: 0.0, duration: 1.3, amp: v * 0.75);
        _tone(ctx, freq: 2093.0, startOffset: 0.0, duration: 0.9, amp: v * 0.28);
        _tone(ctx, freq: 3136.0, startOffset: 0.0, duration: 0.55, amp: v * 0.1);
      case 'soft_harp':
        for (final (i, f) in [392.0, 493.88, 587.33, 783.99].indexed) {
          _tone(ctx, freq: f, startOffset: i * 0.085, duration: 1.15, amp: v * 0.65);
        }
      case 'crystal_drop':
        _tone(ctx, freq: 1318.5, startOffset: 0.0, duration: 0.9, amp: v * 0.6);
        _tone(ctx, freq: 1760.0, startOffset: 0.16, duration: 1.1, amp: v * 0.45);
      case 'japanese_wood':
        _tone(ctx, freq: 720.0, startOffset: 0.0, duration: 0.16, amp: v * 0.85, type: 'triangle');
        _tone(ctx, freq: 540.0, startOffset: 0.22, duration: 0.18, amp: v * 0.75, type: 'triangle');
      case 'subtle_pulse':
        _tone(ctx, freq: 440.0, startOffset: 0.0, duration: 0.35, amp: v * 0.6);
        _tone(ctx, freq: 440.0, startOffset: 0.42, duration: 0.45, amp: v * 0.5);
      default:
        _tone(ctx, freq: 523.25, startOffset: 0.0, duration: 1.2, amp: v);
    }
  } catch (_) {}
}

void _stopAmbient() {
  _ambientTickTimer?.cancel();
  _ambientTickTimer = null;
  try {
    _ambientNoiseSrc?.stop();
  } catch (_) {}
  _ambientNoiseSrc = null;
  _ambientGain = null;
}

void webSetFocusAmbient({
  required String ambientId,
  required bool active,
  required double volume,
}) {
  _stopAmbient();
  if (!active || ambientId == 'none') return;
  final ctx = _getFocusCtx();
  if (ctx == null) return;
  final v = volume.clamp(0.05, 1.0);

  if (ambientId == 'soft_tick') {
    _ambientTickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      try {
        _tone(ctx, freq: 920.0, startOffset: 0.0, duration: 0.03, amp: v * 0.06, type: 'triangle');
      } catch (_) {}
    });
    return;
  }

  try {
    final sr = ctx.sampleRate;
    final len = (sr * 2).toInt();
    final buf = ctx.createBuffer(1, len, sr);
    final data = buf.getChannelData(0).toDart;
    final rng = math.Random(17);
    double last = 0.0;
    for (var i = 0; i < len; i++) {
      final white = rng.nextDouble() * 2.0 - 1.0;
      last = last * 0.94 + white * 0.06;
      data[i] = ambientId == 'gentle_rain' ? (last * 2.4) : (last * 1.2);
    }
    final src = ctx.createBufferSource();
    src.buffer = buf;
    src.loop = true;

    final filter = ctx.createBiquadFilter();
    filter.type = 'lowpass';
    filter.frequency.value = ambientId == 'gentle_rain' ? 1400.0 : 520.0;

    final gain = ctx.createGain();
    gain.gain.value = (ambientId == 'gentle_rain' ? 0.09 : 0.055) * v;

    src.connect(filter);
    filter.connect(gain);
    gain.connect(ctx.destination);
    src.start();

    _ambientNoiseSrc = src;
    _ambientGain = gain;
    final _ = _ambientGain;
  } catch (_) {}
}
