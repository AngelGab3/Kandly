import 'dart:js_interop';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

web.AudioContext? _ctx;
web.GainNode? _gain;
web.BiquadFilterNode? _filter;
web.AudioBufferSourceNode? _noiseSrc;
double _lastGain = 0.0;

void _ensureGraph() {
  if (_ctx != null) return;
  try {
    final ctx = web.AudioContext();
    final sampleRate = ctx.sampleRate;
    final len = (sampleRate * 2).toInt();
    final buf = ctx.createBuffer(1, len, sampleRate);
    final data = buf.getChannelData(0).toDart;
    final rng = math.Random(42);
    for (var i = 0; i < len; i++) {
      data[i] = rng.nextDouble() * 2.0 - 1.0;
    }
    final src = ctx.createBufferSource();
    src.buffer = buf;
    src.loop = true;

    final filter = ctx.createBiquadFilter();
    filter.type = 'bandpass';
    filter.frequency.value = 1800.0;
    filter.Q.value = 0.8;

    final gain = ctx.createGain();
    gain.gain.value = 0.0;

    src.connect(filter);
    filter.connect(gain);
    gain.connect(ctx.destination);
    src.start();

    _ctx = ctx;
    _noiseSrc = src;
    _filter = filter;
    _gain = gain;
  } catch (_) {}
}

void webWritingSoundUpdate({
  required String toolProfile,
  required double velocity,
  required double pressure,
  required double volume,
  required String paperTexture,
}) {
  try {
    _ensureGraph();
    final ctx = _ctx;
    final filter = _filter;
    final gain = _gain;
    if (ctx == null || filter == null || gain == null) return;
    if (ctx.state == 'suspended') {
      ctx.resume();
    }

    final normVel = (velocity / 2.2).clamp(0.0, 1.0);
    final normPress = pressure.clamp(0.4, 1.6);
    final texMul = switch (paperTexture) {
      'smooth' => 0.72,
      'notebook' => 1.18,
      _ => 1.0,
    };
    final (double freq, double q, double baseAmp) = switch (toolProfile) {
      'pencil' => (2650.0, 1.15, 0.065),
      'fountain_pen' => (3200.0, 1.45, 0.042),
      'technical_pen' => (3600.0, 1.6, 0.036),
      'brush' => (1350.0, 0.7, 0.055),
      'highlighter' => (980.0, 0.65, 0.048),
      'eraser' => (720.0, 0.55, 0.072),
      'lasso' => (1850.0, 1.8, 0.022),
      _ => (2400.0, 1.0, 0.05),
    };

    filter.frequency.setTargetAtTime(freq, ctx.currentTime, 0.025);
    filter.Q.setTargetAtTime(q, ctx.currentTime, 0.025);
    final target = (baseAmp * (0.28 + 0.72 * normVel) * (0.7 + 0.25 * normPress) * volume * texMul)
        .clamp(0.0, 0.14);
    if ((target - _lastGain).abs() > 0.002) {
      gain.gain.setTargetAtTime(target, ctx.currentTime, 0.02);
      _lastGain = target;
    }
  } catch (_) {}
}

void webWritingSoundClick({
  required String kind,
  required double volume,
}) {
  try {
    _ensureGraph();
    final ctx = _ctx;
    if (ctx == null) return;
    if (ctx.state == 'suspended') {
      ctx.resume();
    }
    final osc = ctx.createOscillator();
    final g = ctx.createGain();
    final freq = switch (kind) {
      'ruler' => 420.0,
      'snap' => 680.0,
      'lasso' => 540.0,
      _ => 500.0,
    };
    osc.type = 'triangle';
    osc.frequency.setValueAtTime(freq, ctx.currentTime);
    osc.frequency.exponentialRampToValueAtTime(freq * 0.45, ctx.currentTime + 0.045);

    g.gain.setValueAtTime((0.06 * volume).clamp(0.005, 0.12), ctx.currentTime);
    g.gain.exponentialRampToValueAtTime(0.0001, ctx.currentTime + 0.05);

    osc.connect(g);
    g.connect(ctx.destination);
    osc.start(ctx.currentTime);
    osc.stop(ctx.currentTime + 0.055);
  } catch (_) {}
}

void webWritingSoundStop() {
  try {
    final ctx = _ctx;
    final gain = _gain;
    if (ctx == null || gain == null) return;
    gain.gain.setTargetAtTime(0.0, ctx.currentTime, 0.025);
    _lastGain = 0.0;
    // keep _noiseSrc running silently so next stroke starts with zero latency
    final _ = _noiseSrc;
  } catch (_) {}
}
