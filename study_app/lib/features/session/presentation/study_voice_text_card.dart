import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../scratchpad/presentation/scratchpad_latex_bar.dart';

String _formatMmSs(int totalMs) {
  final safeSec = math.max(0, (totalMs / 1000).floor());
  final mins = (safeSec ~/ 60).toString().padLeft(2, '0');
  final secs = (safeSec % 60).toString().padLeft(2, '0');
  return '$mins:$secs';
}

class StudyVoicePane extends StatelessWidget {
  const StudyVoicePane({
    super.key,
    required this.recording,
    required this.pushToTalkHold,
    required this.elapsedSeconds,
    required this.recordedBytes,
    this.isPlayingAudio = false,
    this.playbackPositionMs = 0,
    this.playbackDurationMs = 0,
    this.onTogglePlayAudio,
    this.onSeekAudio,
    required this.onStartHold,
    required this.onEndHold,
    required this.onToggleTap,
    required this.onClearAudio,
  });

  final bool recording;
  final bool pushToTalkHold;
  final int elapsedSeconds;
  final Uint8List? recordedBytes;
  final bool isPlayingAudio;
  final int playbackPositionMs;
  final int playbackDurationMs;
  final VoidCallback? onTogglePlayAudio;
  final ValueChanged<int>? onSeekAudio;
  final VoidCallback onStartHold;
  final VoidCallback onEndHold;
  final VoidCallback onToggleTap;
  final VoidCallback onClearAudio;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final maxDurMs = math.max(playbackDurationMs, 1000);
    final clampedPosMs = playbackPositionMs.clamp(0, maxDurMs);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: k.surfaceSunken,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: k.borderSubtle),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onLongPressStart: (_) {
              HapticFeedback.mediumImpact();
              onStartHold();
            },
            onLongPressEnd: (_) {
              if (pushToTalkHold) onEndHold();
            },
            child: Semantics(
              button: true,
              label: recording
                  ? 'Detener grabación de voz'
                  : 'Grabar voz (toque o mantener pulsado)',
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () {
                  HapticFeedback.mediumImpact();
                  onToggleTap();
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: recording ? k.dangerSoft : k.accentSoft,
                    border: Border.all(
                      color: recording ? k.danger : k.accentCta,
                      width: 1.6,
                    ),
                  ),
                  child: Icon(
                    recording
                        ? CupertinoIcons.stop_fill
                        : CupertinoIcons.mic_fill,
                    size: 28,
                    color: recording ? k.danger : k.accentInk,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            recording
                ? 'Grabando (${elapsedSeconds}s · ${_formatMmSs(elapsedSeconds * 1000)}) · Toca para detener'
                : 'Toca o mantén pulsado para explicar con tu voz',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: recording ? k.danger : k.inkPrimary,
              fontWeight: FontWeight.w500,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Puedes hablar en español, inglés o combinar términos técnicos.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall,
          ),
          if (recordedBytes != null && !recording) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              decoration: BoxDecoration(
                color: k.surfaceRaised,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: k.borderSubtle),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Semantics(
                        button: true,
                        label: isPlayingAudio
                            ? 'Pausar grabación'
                            : 'Escuchar grabación',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: onTogglePlayAudio == null
                              ? null
                              : () {
                                  HapticFeedback.selectionClick();
                                  onTogglePlayAudio!();
                                },
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: k.accentSoft,
                              border: Border.all(
                                color: k.accent.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Icon(
                              isPlayingAudio
                                  ? CupertinoIcons.pause_fill
                                  : CupertinoIcons.play_fill,
                              size: 18,
                              color: k.accentInk,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                trackHeight: 3.5,
                                thumbShape: const RoundSliderThumbShape(
                                  enabledThumbRadius: 7,
                                ),
                                overlayShape: const RoundSliderOverlayShape(
                                  overlayRadius: 14,
                                ),
                                activeTrackColor: k.accent,
                                inactiveTrackColor: k.borderStrong.withValues(
                                  alpha: 0.45,
                                ),
                                thumbColor: k.accentInk,
                              ),
                              child: Slider(
                                value: clampedPosMs.toDouble(),
                                min: 0,
                                max: maxDurMs.toDouble(),
                                onChanged: onSeekAudio == null
                                    ? null
                                    : (v) => onSeekAudio!(v.round()),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${_formatMmSs(clampedPosMs)} / ${_formatMmSs(playbackDurationMs > 0 ? playbackDurationMs : maxDurMs)}',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: k.inkSecondary,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${(recordedBytes!.lengthInBytes / 1024).round()} KB',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: k.inkMuted,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: () {
                          HapticFeedback.mediumImpact();
                          onToggleTap();
                        },
                        icon: const Icon(CupertinoIcons.mic, size: 15),
                        label: const Text('Volver a grabar'),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: k.danger,
                        ),
                        onPressed: onClearAudio,
                        icon: const Icon(CupertinoIcons.trash, size: 15),
                        label: const Text('Eliminar'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

const List<({String label, String snippet, int cursorOffset})>
    _kTextMathSnippets = [
  (label: r'$…$', snippet: r'$$', cursorOffset: 1),
  (label: 'v⃗', snippet: r'\vec{}', cursorOffset: 5),
  (label: '⟨·,·⟩', snippet: r'\langle , \rangle', cursorOffset: 8),
  (label: '‖·‖', snippet: r'\|\cdot\|', cursorOffset: 9),
  (label: '⇒', snippet: r'\Rightarrow ', cursorOffset: 12),
  (label: '∀', snippet: r'\forall ', cursorOffset: 8),
  (label: '∈ ℝ', snippet: r'\in \mathbb{R}', cursorOffset: 14),
];

class StudyTextPane extends StatelessWidget {
  const StudyTextPane({
    super.key,
    required this.textController,
  });

  final TextEditingController textController;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: textController,
      builder: (_, value, _) {
        final trimmed = value.text.trim();
        final wordCount = trimmed.isEmpty
            ? 0
            : trimmed.split(RegExp(r'\s+')).length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: textController,
              minLines: 6,
              maxLines: 10,
              style: textTheme.bodyLarge,
              decoration: const InputDecoration(
                hintText:
                    'Explica la definición, hipótesis o intuición con tus palabras (español o inglés)...',
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final chip in _kTextMathSnippets)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ActionChip(
                        label: Text(chip.label),
                        visualDensity: VisualDensity.compact,
                        labelStyle: textTheme.labelSmall?.copyWith(
                          color: k.inkPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                        backgroundColor: k.surfaceSunken,
                        side: BorderSide(color: k.borderSubtle),
                        onPressed: () {
                          insertSnippetAtCursor(
                            textController,
                            chip.snippet,
                            cursorOffset: chip.cursorOffset,
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    wordCount == 0
                        ? 'Puedes combinar este texto con fórmulas escritas en la pestaña Pencil.'
                        : '$wordCount ${wordCount == 1 ? 'palabra' : 'palabras'} · combinable con Pencil',
                    style: textTheme.bodySmall?.copyWith(
                      color: k.inkMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                if (trimmed.isNotEmpty)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: k.inkSecondary,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: textController.clear,
                    icon: const Icon(CupertinoIcons.xmark_circle, size: 15),
                    label: const Text('Limpiar'),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}
