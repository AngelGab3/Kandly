import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';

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
    this.phase = PomodoroPhase.focus,
    this.preset = PomodoroPreset.classic25,
    this.workMinutes = 25,
    this.breakMinutes = 5,
    this.remainingSeconds = 25 * 60,
    this.totalSeconds = 25 * 60,
    this.isRunning = false,
    this.completedCycles = 0,
    this.todayFocusMinutes = 0,
    this.pillVisible = false,
  });

  final PomodoroPhase phase;
  final PomodoroPreset preset;
  final int workMinutes;
  final int breakMinutes;
  final int remainingSeconds;
  final int totalSeconds;
  final bool isRunning;
  final int completedCycles;
  final int todayFocusMinutes;
  final bool pillVisible;

  double get progress => totalSeconds <= 0
      ? 0.0
      : (1.0 - (remainingSeconds / totalSeconds)).clamp(0.0, 1.0);

  String get formattedRemaining {
    final m = (remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (remainingSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  PomodoroState copyWith({
    PomodoroPhase? phase,
    PomodoroPreset? preset,
    int? workMinutes,
    int? breakMinutes,
    int? remainingSeconds,
    int? totalSeconds,
    bool? isRunning,
    int? completedCycles,
    int? todayFocusMinutes,
    bool? pillVisible,
  }) => PomodoroState(
    phase: phase ?? this.phase,
    preset: preset ?? this.preset,
    workMinutes: workMinutes ?? this.workMinutes,
    breakMinutes: breakMinutes ?? this.breakMinutes,
    remainingSeconds: remainingSeconds ?? this.remainingSeconds,
    totalSeconds: totalSeconds ?? this.totalSeconds,
    isRunning: isRunning ?? this.isRunning,
    completedCycles: completedCycles ?? this.completedCycles,
    todayFocusMinutes: todayFocusMinutes ?? this.todayFocusMinutes,
    pillVisible: pillVisible ?? this.pillVisible,
  );
}

class PomodoroNotifier extends Notifier<PomodoroState> {
  static const _kFocusMinKey = 'kandly_pomodoro_today_min';
  static const _kFocusDateKey = 'kandly_pomodoro_date';
  Timer? _ticker;

  @override
  PomodoroState build() {
    ref.onDispose(() {
      _ticker?.cancel();
      _ticker = null;
    });
    final prefs = ref.watch(sharedPreferencesProvider);
    final todayStr = _todayKey();
    final savedDate = prefs.getString(_kFocusDateKey);
    final savedMin = savedDate == todayStr
        ? (prefs.getInt(_kFocusMinKey) ?? 0)
        : 0;
    return PomodoroState(todayFocusMinutes: savedMin);
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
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
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  void pause() {
    _ticker?.cancel();
    _ticker = null;
    state = state.copyWith(isRunning: false);
  }

  void reset() {
    _ticker?.cancel();
    _ticker = null;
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

  void skipPhase() {
    _completeCurrentPhase(awardMinutes: false);
  }

  void setPillVisible(bool visible) {
    state = state.copyWith(pillVisible: visible);
  }

  void _onTick() {
    if (!state.isRunning) return;
    if (state.remainingSeconds > 1) {
      state = state.copyWith(remainingSeconds: state.remainingSeconds - 1);
      return;
    }
    _completeCurrentPhase(awardMinutes: true);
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

    if (awardMinutes) {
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
