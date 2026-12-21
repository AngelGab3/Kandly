import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../core/platform/focus_sound_engine.dart';

enum FocusTimerMode {
  timer('Temporizador'),
  pomodoro('Pomodoro'),
  stopwatch('Cronómetro');

  const FocusTimerMode(this.label);
  final String label;
}

enum PomodoroPreset {
  classic25('25/5', 25, 5),
  deep50('50/10', 50, 10),
  focus45('45/15', 45, 15),
  custom('Personalizado', 25, 5);

  const PomodoroPreset(this.label, this.defaultWorkMin, this.defaultBreakMin);
  final String label;
  final int defaultWorkMin;
  final int defaultBreakMin;
}

enum PomodoroPhase { focus, breakTime }

class PomodoroState {
  const PomodoroState({
    this.mode = FocusTimerMode.pomodoro,
    this.phase = PomodoroPhase.focus,
    this.preset = PomodoroPreset.classic25,
    this.workMinutes = 25,
    this.breakMinutes = 5,
    this.remainingSeconds = 25 * 60,
    this.totalSeconds = 25 * 60,
    this.timerHours = 0,
    this.timerMinutes = 25,
    this.timerSeconds = 0,
    this.timerRemainingSeconds = 25 * 60,
    this.timerTotalSeconds = 25 * 60,
    this.stopwatchSeconds = 0,
    this.soundEnabled = true,
    this.focusEndChime = FocusChimeId.zenBowl,
    this.breakEndChime = FocusChimeId.softHarp,
    this.ambientSound = FocusAmbientSound.none,
    this.isRunning = false,
    this.completedCycles = 0,
    this.todayFocusMinutes = 0,
    this.pillVisible = false,
  });

  final FocusTimerMode mode;
  final PomodoroPhase phase;
  final PomodoroPreset preset;
  final int workMinutes;
  final int breakMinutes;
  final int remainingSeconds;
  final int totalSeconds;
  final int timerHours;
  final int timerMinutes;
  final int timerSeconds;
  final int timerRemainingSeconds;
  final int timerTotalSeconds;
  final int stopwatchSeconds;
  final bool soundEnabled;
  final FocusChimeId focusEndChime;
  final FocusChimeId breakEndChime;
  final FocusAmbientSound ambientSound;
  final bool isRunning;
  final int completedCycles;
  final int todayFocusMinutes;
  final bool pillVisible;

  double get progress {
    if (mode == FocusTimerMode.stopwatch) {
      return (stopwatchSeconds % 60) / 60.0;
    }
    if (mode == FocusTimerMode.timer) {
      return timerTotalSeconds <= 0
          ? 0.0
          : (1.0 - (timerRemainingSeconds / timerTotalSeconds)).clamp(0.0, 1.0);
    }
    return totalSeconds <= 0
        ? 0.0
        : (1.0 - (remainingSeconds / totalSeconds)).clamp(0.0, 1.0);
  }

  String get formattedRemaining {
    final secs = switch (mode) {
      FocusTimerMode.pomodoro => remainingSeconds,
      FocusTimerMode.timer => timerRemainingSeconds,
      FocusTimerMode.stopwatch => stopwatchSeconds,
    };
    final h = secs ~/ 3600;
    final m = ((secs % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    if (h > 0) {
      return '$h:$m:$s';
    }
    return '$m:$s';
  }

  PomodoroState copyWith({
    FocusTimerMode? mode,
    PomodoroPhase? phase,
    PomodoroPreset? preset,
    int? workMinutes,
    int? breakMinutes,
    int? remainingSeconds,
    int? totalSeconds,
    int? timerHours,
    int? timerMinutes,
    int? timerSeconds,
    int? timerRemainingSeconds,
    int? timerTotalSeconds,
    int? stopwatchSeconds,
    bool? soundEnabled,
    FocusChimeId? focusEndChime,
    FocusChimeId? breakEndChime,
    FocusAmbientSound? ambientSound,
    bool? isRunning,
    int? completedCycles,
    int? todayFocusMinutes,
    bool? pillVisible,
  }) => PomodoroState(
    mode: mode ?? this.mode,
    phase: phase ?? this.phase,
    preset: preset ?? this.preset,
    workMinutes: workMinutes ?? this.workMinutes,
    breakMinutes: breakMinutes ?? this.breakMinutes,
    remainingSeconds: remainingSeconds ?? this.remainingSeconds,
    totalSeconds: totalSeconds ?? this.totalSeconds,
    timerHours: timerHours ?? this.timerHours,
    timerMinutes: timerMinutes ?? this.timerMinutes,
    timerSeconds: timerSeconds ?? this.timerSeconds,
    timerRemainingSeconds: timerRemainingSeconds ?? this.timerRemainingSeconds,
    timerTotalSeconds: timerTotalSeconds ?? this.timerTotalSeconds,
    stopwatchSeconds: stopwatchSeconds ?? this.stopwatchSeconds,
    soundEnabled: soundEnabled ?? this.soundEnabled,
    focusEndChime: focusEndChime ?? this.focusEndChime,
    breakEndChime: breakEndChime ?? this.breakEndChime,
    ambientSound: ambientSound ?? this.ambientSound,
    isRunning: isRunning ?? this.isRunning,
    completedCycles: completedCycles ?? this.completedCycles,
    todayFocusMinutes: todayFocusMinutes ?? this.todayFocusMinutes,
    pillVisible: pillVisible ?? this.pillVisible,
  );
}

class PomodoroNotifier extends Notifier<PomodoroState> {
  static const _kFocusMinKey = 'kandly_pomodoro_today_min';
  static const _kFocusDateKey = 'kandly_pomodoro_date';
  static const _kFocusChimeKey = 'kandly_pomo_focus_chime_v1';
  static const _kBreakChimeKey = 'kandly_pomo_break_chime_v1';
  static const _kAmbientKey = 'kandly_pomo_ambient_v1';
  Timer? _ticker;

  @override
  PomodoroState build() {
    ref.onDispose(() {
      _ticker?.cancel();
      _ticker = null;
      FocusSoundEngine.setAmbient(FocusAmbientSound.none, active: false);
    });
    final prefs = ref.watch(sharedPreferencesProvider);
    final todayStr = _todayKey();
    final savedDate = prefs.getString(_kFocusDateKey);
    final savedMin = savedDate == todayStr
        ? (prefs.getInt(_kFocusMinKey) ?? 0)
        : 0;
    final focusChime = FocusChimeId.fromWire(prefs.getString(_kFocusChimeKey));
    final breakChimeWire = prefs.getString(_kBreakChimeKey);
    final breakChime = breakChimeWire == null
        ? FocusChimeId.softHarp
        : FocusChimeId.fromWire(breakChimeWire);
    final ambient = FocusAmbientSound.fromWire(prefs.getString(_kAmbientKey));
    return PomodoroState(
      todayFocusMinutes: savedMin,
      focusEndChime: focusChime,
      breakEndChime: breakChime,
      ambientSound: ambient,
    );
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  void _syncAmbient({required bool active}) {
    FocusSoundEngine.setAmbient(
      state.ambientSound,
      active: active && state.soundEnabled,
    );
  }

  void setMode(FocusTimerMode nextMode) {
    if (state.mode == nextMode) return;
    _ticker?.cancel();
    _ticker = null;
    state = state.copyWith(mode: nextMode, isRunning: false);
    _syncAmbient(active: false);
  }

  void toggleSound() {
    HapticFeedback.selectionClick();
    state = state.copyWith(soundEnabled: !state.soundEnabled);
    _syncAmbient(active: state.isRunning);
  }

  void setFocusEndChime(FocusChimeId chime, {bool preview = true}) {
    HapticFeedback.selectionClick();
    state = state.copyWith(focusEndChime: chime);
    ref.read(sharedPreferencesProvider).setString(_kFocusChimeKey, chime.wire);
    if (preview) {
      FocusSoundEngine.playChime(chime);
    }
  }

  void setBreakEndChime(FocusChimeId chime, {bool preview = true}) {
    HapticFeedback.selectionClick();
    state = state.copyWith(breakEndChime: chime);
    ref.read(sharedPreferencesProvider).setString(_kBreakChimeKey, chime.wire);
    if (preview) {
      FocusSoundEngine.playChime(chime);
    }
  }

  void setAmbientSound(FocusAmbientSound ambient) {
    HapticFeedback.selectionClick();
    state = state.copyWith(ambientSound: ambient);
    ref.read(sharedPreferencesProvider).setString(_kAmbientKey, ambient.wire);
    _syncAmbient(active: state.isRunning);
  }

  void previewChime(FocusChimeId chime) {
    HapticFeedback.selectionClick();
    FocusSoundEngine.playChime(chime);
  }

  void setTimerDuration({int? hours, int? minutes, int? seconds}) {
    final h = (hours ?? state.timerHours).clamp(0, 12);
    final m = (minutes ?? state.timerMinutes).clamp(0, 59);
    final s = (seconds ?? state.timerSeconds).clamp(0, 59);
    final total = h * 3600 + m * 60 + s;
    final effective = total > 0 ? total : 60;
    _ticker?.cancel();
    _ticker = null;
    state = state.copyWith(
      timerHours: h,
      timerMinutes: m,
      timerSeconds: s,
      timerRemainingSeconds: effective,
      timerTotalSeconds: effective,
      isRunning: false,
    );
  }

  void selectPreset(PomodoroPreset preset, {int? customWork, int? customBreak}) {
    _ticker?.cancel();
    final work = (customWork ?? preset.defaultWorkMin).clamp(1, 120);
    final brk = (customBreak ?? preset.defaultBreakMin).clamp(1, 45);
    state = state.copyWith(
      preset: preset,
      phase: PomodoroPhase.focus,
      workMinutes: work,
      breakMinutes: brk,
      remainingSeconds: work * 60,
      totalSeconds: work * 60,
      isRunning: false,
    );
  }

  void toggleStartPause() {
    if (state.isRunning) {
      pause();
    } else {
      start();
    }
  }

  void start() {
    if (state.isRunning) return;
    HapticFeedback.selectionClick();
    state = state.copyWith(isRunning: true, pillVisible: true);
    _syncAmbient(active: true);
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  void pause() {
    _ticker?.cancel();
    _ticker = null;
    state = state.copyWith(isRunning: false);
    _syncAmbient(active: false);
  }

  void reset() {
    _ticker?.cancel();
    _ticker = null;
    _syncAmbient(active: false);
    switch (state.mode) {
      case FocusTimerMode.stopwatch:
        state = state.copyWith(stopwatchSeconds: 0, isRunning: false);
      case FocusTimerMode.timer:
        final total =
            state.timerHours * 3600 +
            state.timerMinutes * 60 +
            state.timerSeconds;
        final eff = total > 0 ? total : 60;
        state = state.copyWith(
          timerRemainingSeconds: eff,
          timerTotalSeconds: eff,
          isRunning: false,
        );
      case FocusTimerMode.pomodoro:
        final secs =
            (state.phase == PomodoroPhase.focus
                ? state.workMinutes
                : state.breakMinutes) *
            60;
        state = state.copyWith(
          remainingSeconds: secs,
          totalSeconds: secs,
          isRunning: false,
        );
    }
  }

  void skipPhase() {
    _completeCurrentPhase(awardMinutes: false);
  }

  void setPillVisible(bool visible) {
    state = state.copyWith(pillVisible: visible);
  }

  void _onTick() {
    if (!state.isRunning) return;
    switch (state.mode) {
      case FocusTimerMode.stopwatch:
        state = state.copyWith(stopwatchSeconds: state.stopwatchSeconds + 1);
      case FocusTimerMode.timer:
        if (state.timerRemainingSeconds > 1) {
          state = state.copyWith(
            timerRemainingSeconds: state.timerRemainingSeconds - 1,
          );
          return;
        }
        _ticker?.cancel();
        _ticker = null;
        HapticFeedback.heavyImpact();
        final minsAwarded = (state.timerTotalSeconds / 60).round();
        final nextTodayMin = state.todayFocusMinutes + minsAwarded;
        final prefs = ref.read(sharedPreferencesProvider);
        prefs.setString(_kFocusDateKey, _todayKey());
        prefs.setInt(_kFocusMinKey, nextTodayMin);
        state = state.copyWith(
          timerRemainingSeconds: state.timerTotalSeconds,
          isRunning: false,
          todayFocusMinutes: nextTodayMin,
        );
        _syncAmbient(active: false);
        if (state.soundEnabled) {
          FocusSoundEngine.playChime(state.focusEndChime);
          ref.read(localNotificationServiceProvider).showImmediateNotification(
            title: 'Temporizador finalizado',
            body: 'Completaste tu bloque de estudio en Kandly.',
          );
        }
      case FocusTimerMode.pomodoro:
        if (state.remainingSeconds > 1) {
          state = state.copyWith(remainingSeconds: state.remainingSeconds - 1);
          return;
        }
        _completeCurrentPhase(awardMinutes: true);
    }
  }

  void _completeCurrentPhase({required bool awardMinutes}) {
    _ticker?.cancel();
    _ticker = null;
    HapticFeedback.heavyImpact();

    final wasFocus = state.phase == PomodoroPhase.focus;
    final nextPhase =
        wasFocus ? PomodoroPhase.breakTime : PomodoroPhase.focus;
    final nextSecs =
        (nextPhase == PomodoroPhase.focus
            ? state.workMinutes
            : state.breakMinutes) *
        60;

    var nextCycles = state.completedCycles;
    var nextTodayMin = state.todayFocusMinutes;
    if (wasFocus && awardMinutes) {
      nextCycles += 1;
      nextTodayMin += state.workMinutes;
      final prefs = ref.read(sharedPreferencesProvider);
      prefs.setString(_kFocusDateKey, _todayKey());
      prefs.setInt(_kFocusMinKey, nextTodayMin);
    }

    state = state.copyWith(
      phase: nextPhase,
      remainingSeconds: nextSecs,
      totalSeconds: nextSecs,
      isRunning: false,
      completedCycles: nextCycles,
      todayFocusMinutes: nextTodayMin,
    );
    _syncAmbient(active: false);

    if (awardMinutes && state.soundEnabled) {
      FocusSoundEngine.playChime(
        wasFocus ? state.focusEndChime : state.breakEndChime,
      );
      ref.read(localNotificationServiceProvider).showImmediateNotification(
        title: wasFocus
            ? 'Pomodoro completado · ¡Buen trabajo!'
            : 'Fin del descanso · Listo para enfocar',
        body: wasFocus
            ? 'Completaste ${state.workMinutes} min de estudio profundo. Tómate ${state.breakMinutes} min de descanso.'
            : 'Inicia tu siguiente bloque de ${state.workMinutes} min en Kandly.',
      );
    }
  }
}

final pomodoroProvider = NotifierProvider<PomodoroNotifier, PomodoroState>(
  PomodoroNotifier.new,
);
