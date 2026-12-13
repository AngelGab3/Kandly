import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/kandly_theme.dart';
import '../../core/widgets/kandly_surface_card.dart';
import 'pomodoro_controller.dart';

/// Compact editorial Pomodoro focus card displayed on the Hoy dashboard.
class PomodoroHomeCard extends ConsumerWidget {
  const PomodoroHomeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pomo = ref.watch(pomodoroProvider);
    final notifier = ref.read(pomodoroProvider.notifier);
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final isBreak = pomo.phase == PomodoroPhase.breakTime;
    final phaseColor = isBreak ? k.success : k.accentCta;

    return KandlySurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isBreak ? k.successSoft : k.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  CupertinoIcons.timer,
                  size: 19,
                  color: isBreak ? k.success : k.accentInk,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isBreak ? 'Pomodoro · Descanso' : 'Pomodoro de Enfoque',
                      style: textTheme.titleMedium,
                    ),
                    Text(
                      '${pomo.completedCycles} ciclo(s) · ${pomo.todayFocusMinutes} min hoy',
                      style: textTheme.bodySmall?.copyWith(
                        color: k.inkSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                pomo.formattedRemaining,
                style: textTheme.headlineMedium?.copyWith(
                  color: phaseColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: pomo.progress,
              minHeight: 5,
              backgroundColor: k.surfaceSunken,
              color: phaseColor,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 6,
                children: [
                  for (final preset in const [
                    PomodoroPreset.classic25,
                    PomodoroPreset.deep50,
                    PomodoroPreset.focus45,
                  ])
                    ChoiceChip(
                      label: Text(preset.label),
                      selected: pomo.preset == preset,
                      onSelected: (_) => notifier.selectPreset(preset),
                    ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Personalizar Pomodoro',
                    onPressed: () => showPomodoroSheet(context),
                    icon: Icon(
                      CupertinoIcons.slider_horizontal_3,
                      size: 18,
                      color: k.inkSecondary,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Reiniciar',
                    onPressed: notifier.reset,
                    icon: Icon(
                      CupertinoIcons.arrow_counterclockwise,
                      size: 18,
                      color: k.inkSecondary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  FilledButton.icon(
                    onPressed: notifier.toggleStartPause,
                    icon: Icon(
                      pomo.isRunning
                          ? CupertinoIcons.pause_fill
                          : CupertinoIcons.play_fill,
                      size: 15,
                    ),
                    label: Text(pomo.isRunning ? 'Pausar' : 'Iniciar'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Discreet floating mini-countdown pill shown in the notebook editor while Pomodoro is active.
class PomodoroFloatingPill extends ConsumerWidget {
  const PomodoroFloatingPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pomo = ref.watch(pomodoroProvider);
    if (!pomo.pillVisible && !pomo.isRunning) {
      return const SizedBox.shrink();
    }
    final notifier = ref.read(pomodoroProvider.notifier);
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final isBreak = pomo.phase == PomodoroPhase.breakTime;
    final fg = isBreak ? k.success : k.accentInk;
    final bg = isBreak ? k.successSoft : k.accentSoft;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => showPomodoroSheet(context),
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
              Icon(
                isBreak ? CupertinoIcons.leaf_arrow_circlepath : CupertinoIcons.timer,
                size: 14,
                color: fg,
              ),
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

/// Full interactive Pomodoro modal sheet accessible from both Editor left rail and Hoy.
Future<void> showPomodoroSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: context.kandly.surfaceRaised,
    isScrollControlled: true,
    shape: const ContinuousRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
    ),
    builder: (_) => const _PomodoroSheetBody(),
  );
}

class _PomodoroSheetBody extends ConsumerStatefulWidget {
  const _PomodoroSheetBody();

  @override
  ConsumerState<_PomodoroSheetBody> createState() => _PomodoroSheetBodyState();
}

class _PomodoroSheetBodyState extends ConsumerState<_PomodoroSheetBody> {
  late double _customWork;
  late double _customBreak;

  @override
  void initState() {
    super.initState();
    final s = ref.read(pomodoroProvider);
    _customWork = s.workMinutes.toDouble().clamp(5.0, 90.0);
    _customBreak = s.breakMinutes.toDouble().clamp(1.0, 30.0);
  }

  @override
  Widget build(BuildContext context) {
    final pomo = ref.watch(pomodoroProvider);
    final notifier = ref.read(pomodoroProvider.notifier);
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final isBreak = pomo.phase == PomodoroPhase.breakTime;
    final accent = isBreak ? k.success : k.accentCta;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        14,
        24,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: k.borderStrong,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  isBreak ? 'Descanso Pomodoro' : 'Sesión Pomodoro',
                  style: textTheme.titleLarge,
                ),
              ),
              Text(
                '${pomo.completedCycles} ciclos · ${pomo.todayFocusMinutes} min hoy',
                style: textTheme.labelMedium?.copyWith(color: k.inkSecondary),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Center(
            child: Text(
              pomo.formattedRemaining,
              style: textTheme.displayLarge?.copyWith(
                fontSize: 54,
                color: accent,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: pomo.progress,
              minHeight: 7,
              backgroundColor: k.surfaceSunken,
              color: accent,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: notifier.reset,
                icon: const Icon(CupertinoIcons.arrow_counterclockwise, size: 16),
                label: const Text('Reiniciar'),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: notifier.toggleStartPause,
                icon: Icon(
                  pomo.isRunning
                      ? CupertinoIcons.pause_fill
                      : CupertinoIcons.play_fill,
                  size: 16,
                ),
                label: Text(pomo.isRunning ? 'Pausar' : 'Iniciar'),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: notifier.skipPhase,
                icon: const Icon(CupertinoIcons.forward_end_fill, size: 15),
                label: const Text('Saltar'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text('Presets', style: textTheme.labelMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in PomodoroPreset.values)
                ChoiceChip(
                  label: Text(p.label),
                  selected: pomo.preset == p,
                  onSelected: (_) {
                    if (p == PomodoroPreset.custom) {
                      notifier.selectPreset(
                        p,
                        customWork: _customWork.round(),
                        customBreak: _customBreak.round(),
                      );
                    } else {
                      setState(() {
                        _customWork = p.defaultWorkMin.toDouble();
                        _customBreak = p.defaultBreakMin.toDouble();
                      });
                      notifier.selectPreset(p);
                    }
                  },
                ),
            ],
          ),
          if (pomo.preset == PomodoroPreset.custom) ...[
            const SizedBox(height: 14),
            Text(
              'Enfoque: ${_customWork.round()} min',
              style: textTheme.bodySmall,
            ),
            Slider(
              value: _customWork,
              min: 5,
              max: 90,
              divisions: 17,
              onChanged: (v) {
                setState(() => _customWork = v);
                notifier.selectPreset(
                  PomodoroPreset.custom,
                  customWork: v.round(),
                  customBreak: _customBreak.round(),
                );
              },
            ),
            Text(
              'Descanso: ${_customBreak.round()} min',
              style: textTheme.bodySmall,
            ),
            Slider(
              value: _customBreak,
              min: 1,
              max: 30,
              divisions: 29,
              onChanged: (v) {
                setState(() => _customBreak = v);
                notifier.selectPreset(
                  PomodoroPreset.custom,
                  customWork: _customWork.round(),
                  customBreak: v.round(),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
