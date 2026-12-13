import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/editorial_card.dart';

class StudyVoiceAndTextCard extends StatelessWidget {
  const StudyVoiceAndTextCard({
    super.key,
    required this.textController,
    required this.recording,
    required this.pushToTalkHold,
    required this.elapsedSeconds,
    required this.recordedBytes,
    required this.onStartHold,
    required this.onEndHold,
    required this.onToggleTap,
    required this.onClearAudio,
  });

  final TextEditingController textController;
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
    return EditorialCard(
      radius: 22,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '2. EXPLICACIÓN (VOZ, TEXTO O TRAZOS)',
                style: AppTheme.labelMeta(context, color: k.secondary),
              ),
              Text('⌘/Ctrl+Enter', style: AppTheme.microMeta(context)),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: textController,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(
              hintText:
                  'Explica la definición o idea con tus palabras (español o inglés)...',
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              GestureDetector(
                onLongPressStart: (_) => onStartHold(),
                onLongPressEnd: (_) {
                  if (pushToTalkHold) onEndHold();
                },
                child: Semantics(
                  button: true,
                  label: recording
                      ? 'Detener grabación de voz'
                      : 'Grabar voz (toque o mantener pulsado)',
                  child: OutlinedButton.icon(
                    onPressed: onToggleTap,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: recording ? k.dangerSoft : null,
                      foregroundColor: recording ? k.danger : k.inkPrimary,
                      side: BorderSide(
                        color: recording ? k.accent : k.borderStrong,
                      ),
                    ),
                    icon: Icon(
                      recording ? Icons.stop_circle_rounded : Icons.mic_none_rounded,
                    ),
                    label: Text(
                      recording
                          ? 'Detener (${elapsedSeconds}s)'
                          : 'Mantén o toca para hablar',
                    ),
                  ),
                ),
              ),
              if (recordedBytes != null && !recording)
                InputChip(
                  label: Text(
                    'Audio listo (${(recordedBytes!.lengthInBytes / 1024).round()} KB)',
                  ),
                  onDeleted: onClearAudio,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
