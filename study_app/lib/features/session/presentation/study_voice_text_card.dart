import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/kandly_theme.dart';

class StudyVoicePane extends StatelessWidget {
  const StudyVoicePane({
    super.key,
    required this.recording,
    required this.pushToTalkHold,
    required this.elapsedSeconds,
    required this.recordedBytes,
    required this.onStartHold,
    required this.onEndHold,
    required this.onToggleTap,
    required this.onClearAudio,
  });

  final bool recording;
  final bool pushToTalkHold;
  final int elapsedSeconds;
  final Uint8List? recordedBytes;
  final VoidCallback onStartHold;
  final VoidCallback onEndHold;
  final VoidCallback onToggleTap;
  final VoidCallback onClearAudio;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(24),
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
                child: Container(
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
                ? 'Grabando (${elapsedSeconds}s) · Toca para detener'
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
            const SizedBox(height: 14),
            InputChip(
              avatar: Icon(
                CupertinoIcons.waveform,
                size: 16,
                color: k.accentInk,
              ),
              label: Text(
                'Audio listo (${(recordedBytes!.lengthInBytes / 1024).round()} KB)',
              ),
              onDeleted: onClearAudio,
            ),
          ],
        ],
      ),
    );
  }
}

class StudyTextPane extends StatelessWidget {
  const StudyTextPane({
    super.key,
    required this.textController,
  });

  final TextEditingController textController;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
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
        Text(
          'Puedes combinar este texto con fórmulas escritas en la pestaña Pencil.',
          style: textTheme.bodySmall,
        ),
      ],
    );
  }
}
