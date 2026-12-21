import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/focus_sound_engine.dart';
import '../../core/theme/kandly_theme.dart';
import '../../core/widgets/kandly_anchored_popover.dart';
import 'pomodoro_controller.dart';

/// Discreet floating mini-countdown pill shown in the notebook editor while timer is active.
class PomodoroFloatingPill extends ConsumerWidget {
  const PomodoroFloatingPill({super.key, this.onTapOpen});

  final VoidCallback? onTapOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pomo = ref.watch(pomodoroProvider);
    if (!pomo.pillVisible && !pomo.isRunning) {
      return const SizedBox.shrink();
    }
    final notifier = ref.read(pomodoroProvider.notifier);
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final isBreak =
        pomo.mode == FocusTimerMode.pomodoro &&
        pomo.phase == PomodoroPhase.breakTime;
    final fg = isBreak ? k.success : k.accentInk;
    final bg = isBreak ? k.successSoft : k.accentSoft;

    final modeIcon = switch (pomo.mode) {
      FocusTimerMode.timer => CupertinoIcons.hourglass,
      FocusTimerMode.stopwatch => CupertinoIcons.stopwatch,
      FocusTimerMode.pomodoro =>
        isBreak ? CupertinoIcons.leaf_arrow_circlepath : CupertinoIcons.timer,
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTapOpen ?? () => showPomodoroPopover(context),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: fg.withValues(alpha: 0.35)),
            boxShadow: k.elevationCard,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(modeIcon, size: 14, color: fg),
              const SizedBox(width: 6),
              Text(
                pomo.formattedRemaining,
                style: textTheme.labelMedium?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: notifier.toggleStartPause,
                child: Icon(
                  pomo.isRunning
                      ? CupertinoIcons.pause_fill
                      : CupertinoIcons.play_fill,
                  size: 14,
                  color: fg,
                ),
              ),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: () {
                  notifier.pause();
                  notifier.setPillVisible(false);
                },
                child: Icon(
                  CupertinoIcons.xmark,
                  size: 12,
                  color: k.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// CollaNote-inspired anchored Focus Timer / Pomodoro / Stopwatch popover
/// anchored to the right of the left tool rail with a left-pointing directional arrow.
Future<void> showPomodoroPopover(
  BuildContext context, {
  GlobalKey? anchorKey,
}) {
  return showKandlyAnchoredPopover<void>(
    context: context,
    anchorKey: anchorKey,
    direction: PopoverDirection.right,
    maxWidth: 304,
    maxHeight: 500,
    builder: (_) => const _PomodoroPopoverBody(),
  );
}

/// Backwards-compatible alias that opens the CollaNote-style anchored popover.
Future<void> showPomodoroSheet(
  BuildContext context, {
  GlobalKey? anchorKey,
}) => showPomodoroPopover(context, anchorKey: anchorKey);

class _PomodoroPopoverBody extends ConsumerStatefulWidget {
  const _PomodoroPopoverBody();

  @override
  ConsumerState<_PomodoroPopoverBody> createState() =>
      _PomodoroPopoverBodyState();
}

class _PomodoroPopoverBodyState extends ConsumerState<_PomodoroPopoverBody> {
  late FixedExtentScrollController _hourCtrl;
  late FixedExtentScrollController _minCtrl;
  late FixedExtentScrollController _secCtrl;
  bool _showSounds = false;

  @override
  void initState() {
    super.initState();
    final s = ref.read(pomodoroProvider);
    _hourCtrl = FixedExtentScrollController(initialItem: s.timerHours);
    _minCtrl = FixedExtentScrollController(initialItem: s.timerMinutes);
    _secCtrl = FixedExtentScrollController(initialItem: s.timerSeconds);
  }

  @override
  void dispose() {
    _hourCtrl.dispose();
    _minCtrl.dispose();
    _secCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pomo = ref.watch(pomodoroProvider);
    final notifier = ref.read(pomodoroProvider.notifier);
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final isBreak =
        pomo.mode == FocusTimerMode.pomodoro &&
        pomo.phase == PomodoroPhase.breakTime;
    final ringAccent = isBreak ? k.success : k.accent;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top 3-tab pill switcher: Temporizador | Pomodoro | Cronómetro (CollaNote-inspired)
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: k.surfaceSunken,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: k.borderSubtle),
            ),
            child: Row(
              children: [
                _TimerModeTab(
                  icon: CupertinoIcons.hourglass,
                  tooltip: 'Temporizador',
                  selected: pomo.mode == FocusTimerMode.timer,
                  onTap: () => notifier.setMode(FocusTimerMode.timer),
                ),
                _TimerModeTab(
                  icon: CupertinoIcons.timer,
                  tooltip: 'Pomodoro',
                  selected: pomo.mode == FocusTimerMode.pomodoro,
                  onTap: () => notifier.setMode(FocusTimerMode.pomodoro),
                ),
                _TimerModeTab(
                  icon: CupertinoIcons.stopwatch,
                  tooltip: 'Cronómetro',
                  selected: pomo.mode == FocusTimerMode.stopwatch,
                  onTap: () => notifier.setMode(FocusTimerMode.stopwatch),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Circular dial with bell sound toggle in top-right corner
          SizedBox(
            width: 232,
            height: 224,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(216, 216),
                  painter: _FocusDialRingPainter(
                    progress: pomo.progress,
                    trackColor: k.borderSubtle,
                    fillBgColor: k.surfaceSecondary.withValues(alpha: 0.72),
                    activeColor: ringAccent,
                  ),
                ),
                // Bell sound toggle at top-right (just like CollaNote screenshot)
                Positioned(
                  top: 4,
                  right: 6,
                  child: Tooltip(
                    message: pomo.soundEnabled
                        ? 'Silenciar alerta al finalizar'
                        : 'Activar sonido de alerta',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: notifier.toggleSound,
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: pomo.soundEnabled
                              ? k.accentSoft
                              : k.surfaceSunken,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: pomo.soundEnabled
                                ? k.accent.withValues(alpha: 0.35)
                                : k.borderSubtle,
                          ),
                        ),
                        child: Icon(
                          pomo.soundEnabled
                              ? CupertinoIcons.bell_fill
                              : CupertinoIcons.bell_slash,
                          size: 14,
                          color: pomo.soundEnabled ? k.accentInk : k.inkMuted,
                        ),
                      ),
                    ),
                  ),
                ),

                // Center dial content depending on mode
                if (pomo.mode == FocusTimerMode.timer && !pomo.isRunning)
                  SizedBox(
                    width: 184,
                    height: 144,
                    child: Row(
                      children: [
                        _WheelUnit(
                          controller: _hourCtrl,
                          count: 13,
                          suffix: 'h',
                          onChanged: (v) => notifier.setTimerDuration(hours: v),
                        ),
                        _WheelUnit(
                          controller: _minCtrl,
                          count: 60,
                          suffix: 'm',
                          onChanged: (v) =>
                              notifier.setTimerDuration(minutes: v),
                        ),
                        _WheelUnit(
                          controller: _secCtrl,
                          count: 60,
                          suffix: 's',
                          onChanged: (v) =>
                              notifier.setTimerDuration(seconds: v),
                        ),
                      ],
                    ),
                  )
                else
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        switch (pomo.mode) {
                          FocusTimerMode.timer => 'TEMPORIZADOR',
                          FocusTimerMode.stopwatch => 'CRONÓMETRO',
                          FocusTimerMode.pomodoro =>
                            isBreak ? 'DESCANSO' : 'ENFOQUE',
                        },
                        style: textTheme.labelSmall?.copyWith(
                          color: ringAccent,
                          letterSpacing: 1.0,
                          fontWeight: FontWeight.w700,
                          fontSize: 10.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        pomo.formattedRemaining,
                        style: textTheme.displayLarge?.copyWith(
                          fontSize: 40,
                          color: k.inkPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        pomo.mode == FocusTimerMode.pomodoro
                            ? '${pomo.completedCycles} ciclo(s) · ${pomo.todayFocusMinutes}m hoy'
                            : '${pomo.todayFocusMinutes} min hoy',
                        style: textTheme.labelSmall?.copyWith(
                          color: k.inkMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),

          // Pomodoro quick presets strip
          if (pomo.mode == FocusTimerMode.pomodoro) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final preset in const [
                  PomodoroPreset.classic25,
                  PomodoroPreset.focus45,
                  PomodoroPreset.deep50,
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        notifier.selectPreset(preset);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: pomo.preset == preset
                              ? k.accentSoft
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: pomo.preset == preset
                                ? k.accent.withValues(alpha: 0.45)
                                : k.borderSubtle,
                          ),
                        ),
                        child: Text(
                          preset.label,
                          style: textTheme.labelSmall?.copyWith(
                            color: pomo.preset == preset
                                ? k.accentInk
                                : k.inkSecondary,
                            fontWeight: pomo.preset == preset
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],

          const SizedBox(height: 12),

          // Action row: Reset + Start/Pause pill + optional Skip phase
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: 'Reiniciar',
                visualDensity: VisualDensity.compact,
                onPressed: notifier.reset,
                icon: Icon(
                  CupertinoIcons.arrow_counterclockwise,
                  size: 17,
                  color: k.inkSecondary,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: pomo.isRunning ? k.inkPrimary : ringAccent,
                      foregroundColor:
                          pomo.isRunning ? k.surface : k.onAccent,
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: notifier.toggleStartPause,
                    child: Text(
                      pomo.isRunning ? 'Pausar' : 'Iniciar',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              if (pomo.mode == FocusTimerMode.pomodoro) ...[
                const SizedBox(width: 6),
                IconButton(
                  tooltip: 'Saltar fase',
                  visualDensity: VisualDensity.compact,
                  onPressed: notifier.skipPhase,
                  icon: Icon(
                    CupertinoIcons.forward_end_fill,
                    size: 16,
                    color: k.inkSecondary,
                  ),
                ),
              ],
            ],
          ),

          const SizedBox(height: 10),
          Divider(height: 1, color: k.borderSubtle),
          const SizedBox(height: 6),

          // Expandable musical sound library & ambient bed selector
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => setState(() => _showSounds = !_showSounds),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.music_note_2,
                    size: 14,
                    color: k.accentInk,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Sonidos · ${pomo.focusEndChime.label}',
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(
                        color: k.inkPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(
                    _showSounds
                        ? CupertinoIcons.chevron_up
                        : CupertinoIcons.chevron_down,
                    size: 13,
                    color: k.inkMuted,
                  ),
                ],
              ),
            ),
          ),
          if (_showSounds) ...[
            const SizedBox(height: 6),
            _SoundChipSection(
              label: 'Fin de foco',
              children: [
                for (final c in FocusChimeId.values)
                  _SoundChip(
                    label: c.label,
                    selected: pomo.focusEndChime == c,
                    onTap: () => notifier.setFocusEndChime(c),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _SoundChipSection(
              label: 'Fin de descanso',
              children: [
                for (final c in FocusChimeId.values)
                  _SoundChip(
                    label: c.label,
                    selected: pomo.breakEndChime == c,
                    onTap: () => notifier.setBreakEndChime(c),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _SoundChipSection(
              label: 'Fondo de concentración',
              children: [
                for (final a in FocusAmbientSound.values)
                  _SoundChip(
                    label: a.label,
                    selected: pomo.ambientSound == a,
                    onTap: () => notifier.setAmbientSound(a),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SoundChipSection extends StatelessWidget {
  const _SoundChipSection({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return Align(
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 5),
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: k.inkMuted,
                fontWeight: FontWeight.w600,
                fontSize: 10.5,
              ),
            ),
          ),
          Wrap(spacing: 5, runSpacing: 5, children: children),
        ],
      ),
    );
  }
}

class _SoundChip extends StatelessWidget {
  const _SoundChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? k.accentSoft : k.surfaceSunken,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? k.accent.withValues(alpha: 0.45)
                : k.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: selected ? k.accentInk : k.inkSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 11,
          ),
        ),
      ),
    );
  }
}

class _TimerModeTab extends StatelessWidget {
  const _TimerModeTab({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return Expanded(
      child: Tooltip(
        message: tooltip,
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            height: 30,
            decoration: BoxDecoration(
              color: selected ? k.accentCta : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Icon(
              icon,
              size: 16,
              color: selected ? k.onAccent : k.inkSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _WheelUnit extends StatelessWidget {
  const _WheelUnit({
    required this.controller,
    required this.count,
    required this.suffix,
    required this.onChanged,
  });

  final FixedExtentScrollController controller;
  final int count;
  final String suffix;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return Expanded(
      child: CupertinoPicker(
        scrollController: controller,
        itemExtent: 28,
        magnification: 1.08,
        squeeze: 1.15,
        useMagnifier: true,
        selectionOverlay: Container(
          decoration: BoxDecoration(
            color: k.accentSoft.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        onSelectedItemChanged: onChanged,
        children: [
          for (var i = 0; i < count; i++)
            Center(
              child: Text(
                '$i $suffix',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: k.inkPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FocusDialRingPainter extends CustomPainter {
  const _FocusDialRingPainter({
    required this.progress,
    required this.trackColor,
    required this.fillBgColor,
    required this.activeColor,
  });

  final double progress;
  final Color trackColor;
  final Color fillBgColor;
  final Color activeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final radius = math.min(size.width, size.height) * 0.5 - 6.0;

    // Soft interior disc
    canvas.drawCircle(center, radius, Paint()..color = fillBgColor);

    // Outer hairline ring
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );

    // Progress arc
    final sweep = progress.clamp(0.0, 1.0) * 2 * math.pi;
    if (sweep > 0.01) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi * 0.5,
        sweep,
        false,
        Paint()
          ..color = activeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.6
          ..strokeCap = StrokeCap.round,
      );
    }

    // Indicator dot on top / current progress angle
    final angle = -math.pi * 0.5 + sweep;
    final dotPos = Offset(
      center.dx + radius * math.cos(angle),
      center.dy + radius * math.sin(angle),
    );
    canvas.drawCircle(dotPos, 4.5, Paint()..color = activeColor);
    canvas.drawCircle(dotPos, 2.2, Paint()..color = fillBgColor);
  }

  @override
  bool shouldRepaint(covariant _FocusDialRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.trackColor != trackColor;
}
